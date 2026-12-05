---
name: vaultwarden-session
description: Reuse the owner's unlocked Vaultwarden (Bitwarden CLI) session in any repository through ~/bin/bw-session. Use before any bw, BW_SESSION, Vaultwarden or secret materialization step (nabla-compose render_from_bitwarden.py, materialize_runtime.py, import_env_to_bitwarden.py, provision-*.py), so the agent never asks for the vault in every session.
---

# Vaultwarden session

Owner decision (04/12/2026): the agent reuses the session the owner unlocked
in the main shell. It never asks for it in each session or chat, and never
unlocks the vault itself.

## Tools (dotfiles `~/bin`)

| Command | Who runs it | Effect |
|---|---|---|
| `bw-unlock` / `bw-unlocked` | owner | unlock, and store the session automatically |
| `bw-session save` | owner, in the unlocked shell | store `$BW_SESSION` |
| `bw-session check` | agent | exit 0 when a stored or exported session is unlocked |
| `bw-session run CMD [ARGS]` | agent | run CMD with `BW_SESSION` (and its data dir) |
| `bw-session clear` | owner | forget the stored session |

The session is stored in `$XDG_RUNTIME_DIR/bw-session` (per-user tmpfs,
directory 0700, file 0600, cleared at logout or reboot), next to
`bw-session.appdata`. A session only unlocks the data dir it was created with:
the owner's shell uses `BITWARDENCLI_APPDATA_DIR=~/.config/bitwarden-aa`, not the
default `~/.config/Bitwarden CLI`, so `bw-session` stores and restores it.
Every use is checked with `bw unlock --check`.

## Rules

- Run every secret step as `bw-session run <command>`, with the repository's
  own interpreter when it needs dependencies, e.g. in nabla-compose:
  `bw-session run .venv/bin/python scripts/secrets/materialize_runtime.py --app <app> --verify --ssh truenas`.
- Never print, copy, log or commit the session or a secret value. Check presence
  only; grep logs for leaked values before keeping them.
- Never call `bw unlock`, `bw login`, `bw-unlock` or `bw-unlocked` yourself, and
  never read the GNOME keyring or `pass` entries they use.
- When `bw-session check` fails, ask the owner **once** per session to run
  `bw-session save` in the unlocked main shell (or `bw-unlocked`), park the
  secret step and keep working on the rest. Do not ask again before the owner
  answers.
- A new `bw unlock` makes the previous session key useless: when a stored
  session stops working, ask once again rather than retrying.
