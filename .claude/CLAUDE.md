# Instructions globales — Claude Code

Communiquer en **français**, avec le niveau d'expertise DevSecOps/sécurité d'un ingénieur senior. Les instructions de chaque dépôt restent prioritaires sur les préférences générales.

## Contexte et livrables

- **Personnel** : workstation Linux/Bash, GitHub personnel ; documentation, roadmaps et descriptions de PR en français. Code/identifiants selon le dépôt.
- **Job** : Mac/ZSH, GitHub Enterprise ; conversation en français, livrables professionnels (code, docs, commits et PR) en anglais. Ne jamais citer le nom de l'employeur ni réutiliser un identifiant interne dans un dépôt personnel.
- Confirmer le contexte par le checkout/remote ; ne pas inférer Job/perso du système d'exploitation seul.

## Accès et coût des diagnostics

- **Claude Code sur workstation réellement connectée** : choisir explicitement `AGENT_EXECUTION_MODE=workstation`; utiliser CPU local, outils déjà installés, `uv`/Just/mise, tests ciblés et sondes LAN à délai borné. Seul un accès réellement vérifié autorise la conclusion runtime.
- **Codex distant / API-only / environnement restreint** : garder `AGENT_EXECUTION_MODE=offline` (défaut). Se limiter au code, GitHub PR/CI, à la documentation et aux tests exécutables ; ne jamais tenter SSH/Docker/TrueNAS/pfSense/Vaultwarden ou inventer un PASS. Fournir la commande de réception à exécuter sur la workstation.
- Lire `AGENTS.md` du dépôt et **un skill pertinent à la fois** ; charger les références lourdes seulement pour un besoin identifié. Préférer `git diff`/recherches ciblées aux lectures récursives et aux logs entiers.

## Édition, Git et sécurité

- Respecter `.editorconfig` (par défaut 2 espaces, Makefile excepté) ; commenter le pourquoi, sans verbosité inutile.
- Indexer uniquement **ses propres fichiers explicitement** (`git add <fichier>`), jamais `git add -A`, `git add .` ni `git commit -a`. Ne pas mélanger les modifications de l'utilisateur ; demander arbitrage si un fichier mélange les deux.
- Travailler sur une branche de fonctionnalité, tester avant publication, conserver la PR Draft tant que les contrôles requis manquent ; ne jamais fusionner sans autorisation.
- **Vaultwarden** : toute étape `bw`/secret passe par `bw-session run` (skill [vaultwarden-session](../.agents/skills/vaultwarden-session/SKILL.md)). Si `bw-session check` échoue et que la YubiKey est branchée, déverrouiller via `bw-unlock` (pass/GPG sur la YubiKey) puis `bw-session store`, sans demander ; ne jamais saisir ni afficher le mot de passe maître.

## Autonomie tant que la YubiKey est branchée (décision du 06/12/2026)

Sur la workstation, quand la YubiKey est connectée (`ykman list` ou `gpg --card-status` la voit), agir sans demander confirmation :

- **Git** : pousser les branches de travail et de PR après L2/L3 verts, puis rendre compte du SHA. Le push SSH passe par le terminal du propriétaire (hook `guard-yubikey-push.sh`).
- **TrueNAS** : SSH (`ssh truenas`, ControlMaster `ssht`) pour lectures, `check` puis `apply` des scripts versionnés, redémarrages et applies de configuration déjà mergée (skill `truenas-ops`).
- **Vaultwarden** : lire et matérialiser les secrets via `bw-session run`, déverrouiller via `bw-unlock`.

Si la YubiKey est absente ou qu'une opération attend le PIN/la touche sans réponse, ne pas insister : marquer l'étape `NOT_RUN`, continuer le reste et la noter pour le bilan. Restent toujours au propriétaire : merge, force-push sans lease, push sur `master`/`main`, rotation de secret, nouvelle exposition WAN, suppression de données.
- Ne jamais contourner hooks, quality gates, SAST/SCA/DAST ou scan secrets. Ne pas afficher `.env`, `env`/`printenv`, tokens, PIN ou clés ; vérifier uniquement la présence sans afficher la valeur. Pas de commande destructive/secret enchaînée dans un heredoc opaque.
- Distinguer `CODED`, `TESTED`, `DEPLOYED`, `ACCEPTED`, `NOT_RUN` ; signifier les preuves absentes et le SHA visé.
- **Fichiers de travail sur la workstation Linux** : `/tmp` (scratchpad, clones temporaires) est un tmpfs effacé au reboot. Ce qui doit survivre — journaux de gate et de tests, corps de PR, messages de commit, scripts de push lancés dans le terminal du propriétaire, diagnostics en lecture seule — va dans `~/w/<dépôt>-ops/`, hors git (`~/w/nabla-ops/` pour les dépôts Nabla). Jamais de plan OpenTofu sauvegardé ni de secret en clair : supprimer le plan après l'apply. Un script qui modifie l'infra ou des secrets est commité dans son dépôt avant d'être exécuté.

Le skill spécialisé [Talos](../.agents/skills/talos-os-expert/SKILL.md) et les guides tiers doivent être ouverts **à la demande**, jamais préchargés.

## Pass commun personnel (sur demande)

- Depuis un clone personnel isolé, propre et sur sa branche de travail : utiliser le moteur revu `pass-triage` de `nabla-openclaw` (protocole 2), installé par le propriétaire ; jamais dans le HOME actif ni dans un dépôt Job.
- Après contrôle de la PR et lecture des instructions du dépôt : `pass-triage start --root "$(git rev-parse --show-toplevel)"`, suivre l'ITEM, puis `pass-triage check` et `pass-triage report` avec le même `--root`. Le moteur ne remplace pas les gates ni le triage spécialisé du dépôt.
- Avant le compte rendu final, chaque message contient un appel d'outil effectif ; suivre les preuves du script et ne pas décider seul du silence. Si indisponible : conserver le workflow local, `NOT_RUN` pour ce moteur ; ne pas installer automatiquement. [Code du moteur](https://github.com/AlbanAndrieu/nabla-openclaw/blob/master/scripts/coder/devbox-pass-triage.py), [contrat d'extensions](https://github.com/AlbanAndrieu/nabla-openclaw/pull/57) : ajouter seulement un adaptateur dotfiles si nécessaire, pas de moteur concurrent. Migration NOT_RUN avant parité. Recette : [moteur commun](https://github.com/AlbanAndrieu/nabla-openclaw/blob/master/docs/pass-triage-local.md).

## Coordination des PR personnelles

- Vérifier d'abord les PR ouvertes, leur `base`, leur `HEAD` et les fichiers modifiés ; **réutiliser la PR compatible** et éviter deux auteurs sur la même politique/skill.
- Avant d'éditer : rebase après fetch de la base dans une worktree isolée, résoudre et tester les conflits. Pas de force-push sans décision explicite et lease vérifiée ; ne jamais toucher la branche par défaut.
- Grouper les petites corrections et la documentation liée dans **un lot cohérent testé**, puis publier une fois ; ne pas créer/pousser une micro-PR. Exceptions : correctif urgent de stabilité/sécurité en production ou migration interservices achevée avec dépendances mises à jour.
- Aucun merge/Ready/CI automatique ; préserver les gates du dépôt. Si aucune PR ne convient, accumuler le travail plutôt que créer une PR de pure forme. Tests Workstation et runtime absents = `NOT_RUN`.

