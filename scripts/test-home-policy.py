#!/usr/bin/env python3
"""Offline regression tests; fixtures are staged only in throwaway Git repos."""

from __future__ import annotations

import importlib.util
import os
from pathlib import Path
import subprocess
import tempfile
import unittest

# Git hooks export GIT_DIR/GIT_INDEX_FILE/...: without this, fixture commands
# would hit the repository being committed instead of the throwaway repos.
for _var in [k for k in os.environ if k.startswith("GIT_")]:
    del os.environ[_var]

MODULE_PATH = Path(__file__).with_name("check-home-policy.py")
spec = importlib.util.spec_from_file_location("check_home_policy", MODULE_PATH)
assert spec and spec.loader
policy = importlib.util.module_from_spec(spec)
spec.loader.exec_module(policy)


class HomePolicyTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        subprocess.run(["git", "init", "-q", str(self.root)], check=True)

    def stage(self, rel: str, content: str) -> None:
        path = self.root / rel
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(content, encoding="utf-8")
        # -f: fixtures simulate already-tracked files; the owner's global
        # excludesFile (e.g. .env.*) must not change the test outcome.
        subprocess.run(["git", "-C", str(self.root), "add", "-f", "--", rel], check=True)

    def assert_block(self, code: str):
        result = policy.audit(self.root)
        self.assertEqual("BLOCKED", result["status"])
        self.assertIn(code, {x["code"] for x in result["findings"]})

    def test_legacy_bootstrap_refuses_force_without_mutation(self):
        bootstrap = MODULE_PATH.parents[1] / "bootstrap.sh"
        result = subprocess.run(
            ["bash", str(bootstrap), "--force"],
            capture_output=True,
            text=True,
            check=False,
            timeout=5,
        )
        self.assertEqual(2, result.returncode)
        self.assertIn("BLOCKED", result.stderr)

    def test_only_staged_paths_and_no_live_home_scan(self):
        self.stage("README.md", "public\n")
        (self.root / ".env.secret").write_text("NEVER_READ_ME=1\n")
        result = policy.audit(self.root)
        self.assertEqual("PASS", result["status"])
        self.assertEqual(1, result["tracked_count"])
        self.assertTrue(result["offline"])
        self.assertFalse(result["mutations"])

    def test_block_sensitive_tracking(self):
        self.stage(".terraform.d/credentials.tfrc.json", "{}")
        self.assert_block("TRACKED_PRIVATE_PATH")

    def test_legacy_tracked_env_requires_review(self):
        self.stage(".env.local", "FASTAPI_ENV=development\n")
        self.assertEqual("REVIEW", policy.audit(self.root)["status"])

    def test_staged_index_not_dirty_live_file(self):
        self.stage(".docker/config.json", '{"auths":{}}')
        (self.root / ".docker/config.json").write_text('{"auths":{"x":{"auth":"fake-do-not-print"}}}')
        result = policy.audit(self.root)
        self.assertEqual("REVIEW", result["status"])
        self.assertNotIn("fake-do-not-print", str(result))

    def test_env_local_literal_secret_blocked(self):
        self.stage(".env.local", "OPENAI_API_KEY=fake-do-not-print\n")
        self.assert_block("ENV_LOCAL_INLINE_SECRET")

    def test_duplicate_unit_environment_detected(self):
        self.stage(
            ".config/systemd/user/test.service",
            """[Service]
ExecStart=/bin/true
Environment=OPENAI_API_KEY=fake-do-not-print
Environment=SAFE=1
""",
        )
        self.assert_block("INLINE_UNIT_SECRET_FIELD")

    def test_docker_inline_auth_not_echoed(self):
        self.stage(".docker/config.json", '{"auths":{"ghcr.io":{"auth":"fake-do-not-print"}}}')
        self.assert_block("DOCKER_EMBEDDED_AUTH")
        self.assertNotIn("fake-do-not-print", str(policy.audit(self.root)))

    def test_poetry_credentials_not_echoed(self):
        self.stage(".config/pypoetry/auth.toml", '[http-basic.example]\npassword="fake-do-not-print"\n')
        self.assert_block("POETRY_INLINE_CREDENTIAL")
        self.assertNotIn("fake-do-not-print", str(policy.audit(self.root)))

    def test_plain_kubeconfig_rejected(self):
        self.stage(".kube/config.sops.yaml", "apiVersion: v1\nkind: Config\ntoken: not-encrypted\n")
        self.assert_block("KUBECONFIG_NOT_ENCRYPTED")

    def test_npm_literal_token_rejected(self):
        self.stage(".npmrc", "//example.org/:_authToken=fake-token-123\n")
        self.assert_block("NPM_LITERAL_AUTH")

    def test_npm_env_variable_allowed(self):
        self.stage(".npmrc", "//example.org/:_authToken=$" + "{NPM_TOKEN}\n")
        self.assertEqual("PASS", policy.audit(self.root)["status"])

    def test_user_unit_inventory_no_command_leakage(self):
        self.stage(
            ".config/systemd/user/demo.service",
            """[Unit]
After=network-online.target
Wants=network-online.target
[Service]
ExecStart=/bin/true --example
[Install]
WantedBy=default.target
""",
        )
        result = policy.audit(self.root)
        self.assertEqual("PASS", result["status"])
        unit = result["user_units"][0]
        self.assertEqual(["network-online.target"], unit["after"])
        self.assertNotIn("/bin/true", str(result))

    def test_repeated_systemd_dependencies_accumulate(self):
        self.stage(
            ".config/systemd/user/demo.service",
            """[Unit]
After=network-online.target
After=graphical-session.target
[Service]
ExecStart=/bin/true
""",
        )
        unit = policy.audit(self.root)["user_units"][0]
        self.assertEqual(["graphical-session.target", "network-online.target"], unit["after"])

    def test_inline_user_service_secret_blocked(self):
        self.stage(
            ".config/systemd/user/demo.service",
            """[Service]
ExecStart=/bin/true
Environment=OPENAI_API_KEY=fake-do-not-print
""",
        )
        self.assert_block("INLINE_UNIT_SECRET_FIELD")
        self.assertNotIn("fake-do-not-print", str(policy.audit(self.root)))


if __name__ == "__main__":
    unittest.main()
