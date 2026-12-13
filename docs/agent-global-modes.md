# Modes d'exécution des agents personnels

Ces instructions ne remplacent pas les `AGENTS.md` des projets : elles
routent Claude Code sur workstation et Codex distant selon **l'accès réel**.

| Mode | Capacité | Validation |
| --- | --- | --- |
| `offline` (par défaut) | GitHub/repo, code, docs, tests disponibles | Séparer statique, CI et `NOT_RUN` runtime |
| `workstation` (opt-in explicite) | CPU/uv/Just/mise, Docker local et LAN si accessibles | Tests locaux et preuves réseau datées |
| Indéterminé | Ne pas inférer depuis l'OS ou le nom de l'agent | Se comporter comme `offline` |

`AGENT_EXECUTION_MODE=workstation` n'autorise pas les opérations destructives.
Utiliser les scripts `agent-diagnostics.sh` propres aux dépôts
`nabla-compose` et `fastapi-sample`, sans dupliquer leurs implémentations.
`AGENT_EXECUTION_MODE=offline` bloque toute prétention à une recette LAN.

## Politique de tokens

1. Charger une seule instruction globale courte, puis l'agent du dépôt.
2. Charger le skill correspondant **au déclencheur**, sans tous les skills.
3. Lire seulement le fichier/section de référence nécessaire, et un diff borné.
4. Conserver de petites sorties structurées et les logs originaux dans des fichiers privés.
5. Éviter les appels réseau/CI redondants ; ne jamais réduire une gate de sécurité.

Le skill Talos global, auparavant très volumineux, est désormais un point de
routage ; les exemples complets se trouvent dans
[la référence Talos](../.agents/skills/talos-os-expert/references/talos-guide.md).

## Protocole multi-dépôts — un seul propriétaire de modification

La préférence opérateur est **PR existante d'abord**, mise à jour de la branche
sur la base courante et résolution des conflits **avant les changements**.
Une PR reste propriétaire des fichiers agents/skills/roadmap qu'elle modifie ;
une deuxième PR fonctionnelle ne les réécrit pas en parallèle. Pour un rebase
qui exige de réécrire l'historique publié, ne faire qu'un `--force-with-lease`
explicitement autorisé et réinspecter la tête ; sinon choisir un merge revu.

**Cadence :** accumuler les petits correctifs et publier une seule unité
fonctionnelle ou documentaire cohérente après les tests ciblés et le gate
local du dépôt. Exceptions : sécurité/disponibilité en production et migration
structurante terminée nécessitant la synchronisation des dépendants. Une
approbation de coupure du homelab ne vaut ni autorisation de perdre des données
ni de contourner les secrets. L'automatisation n'effectue pas le merge.

## Moteur commun : un seul exécutable personnel

Le code et les profils de `pass-triage` sont maintenus dans
[nabla-openclaw](https://github.com/AlbanAndrieu/nabla-openclaw/blob/master/docs/pass-triage-local.md).
Après revue et merge de la version protocole 2, installer depuis un clone
OpenClaw propre au SHA approuvé avec son installateur utilisateur.
Aucune copie du moteur ni installation implicite par les dotfiles.
Les instructions globales routent Codex et Claude vers la même CLI,
et conservent les outils spécialisés prioritaires des dépôts.

Le HOME réel peut être un checkout de dotfiles : ne jamais y lancer la
passe. Pour modifier ce dépôt, préparer un clone indépendant, une branche
de travail synchronisée sur `main` et vérifier la PR existante avant
`pass-triage start --root "$(git rev-parse --show-toplevel)"`.
Le mode local n'autorise ni publication automatique ni accès aux secrets
ou à la configuration professionnelle. Garder les validations runtime
`NOT_RUN` sans réception réelle. Gates locales de ce dépôt : voir
`scripts/check-agent-instructions.py` et les tests des hooks existants.

## CI de publication — contrôles non contournables

- Aucune directive globale de skip GitHub Actions dans les commits de branches de PR (y compris les messages de synchronisation hérités des releases) : `[skip ci]`, `[ci skip]`, `[no ci]`, `[skip actions]`, `[actions skip]`, `skip-checks: true`. Utiliser un message de merge explicite et neutre lors d'une synchronisation revue.
- Les contrôles requis s'exécutent en Draft et Ready ; seuls les jobs facultatifs peuvent être différés par des conditions de workflow. Ne pas changer les rulesets ni utiliser `pull_request_target` pour exécuter le code de la PR. Vérifier les checks du HEAD exact ; pas de faux PASS. Les commits du bot release sur la branche principale sont une exception distincte.
