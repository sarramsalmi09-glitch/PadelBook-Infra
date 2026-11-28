# PadelBook : infrastructure AWS (déploiement)

Projet ING-4-CIM, encadré par M. Hamdi Chebbi. Application de réservation de terrains de padel.

**Équipe** : MSALMI Sarra (déploiement, L4 à L7), BARAKET Chaima, HAGGUI Maram, HDHILI Molka.

Ce dépôt contient l'infrastructure **3 tiers** déployée sur AWS Academy Learner Lab (région us-east-1), **uniquement avec Terraform** (Infrastructure as Code). Le frontend est décrit dans [README-frontend.md](README-frontend.md).

## Architecture

    Internet
       |
     [ALB]  (sous-réseaux publics, 2 zones)       <- port 80 seulement
       |
     [Serveurs applicatifs]  (ASG 2 à 3, sous-réseaux privés, 2 zones)
       |                                   ^
       |                          [Instance NAT] (SSH /32 + sortie Internet)
       |
     [RDS MySQL]  (sous-réseaux privés "data", chiffrée)

Supervision : dashboard CloudWatch, 3 alarmes, logs nginx (groupe `/padelbook/nginx`).
Stockage : bucket S3 `padelbook-app-<compte>` (secret de la base, privé, chiffré, versionné).

## Structure du dépôt

- `infra/` : code Terraform (`main.tf`, `env/dev.tfvars`, modules `reseau`, `donnees`, `stockage`, `supervision`)
- `scripts/` : scripts de démonstration et d'exploitation
- `docs/` : journaux, rapport de coûts, sécurité
- à la racine : frontend (`index.html`, `css/`, `js/`, `pages/`, `assets/`)

## Utilisation (dans Git Bash)

Avant chaque session : copier les identifiants du Learner Lab, puis mettre ton IP publique en `/32` dans `infra/env/dev.tfvars` (variable `admin_cidrs`). L'IP s'obtient avec `curl -s https://checkip.amazonaws.com`.

| Action | Commande |
|---|---|
| Construire l'infrastructure | `bash scripts/apply.sh` |
| Vérifier (site, 2 zones, NAT, base) | `bash scripts/verifier.sh` |
| Requête SQL sur la base | `bash scripts/sql.sh "SELECT * FROM courts;"` |
| Se connecter à un serveur (via la NAT) | `bash scripts/ssh-app.sh un "commande"` |
| Test de panne (supprime un serveur) | `bash scripts/test-panne.sh` |
| Démo d'alarme | `bash scripts/demo-alarme.sh nginx` ou `cpu` |
| Restaurer la base depuis un snapshot | `bash scripts/restaurer.sh` |
| **Tout détruire (obligatoire en fin de session)** | `bash scripts/destroy.sh` |

`destroy.sh` prend d'abord un snapshot de la base, puis détruit tout et vérifie qu'il ne reste rien.

## Objectifs et résultats mesurés

| Objectif du cahier | Mesure |
|---|---|
| Reconstruction complète < 25 min | 8 min 38 s (518 s) |
| Remplacement d'un serveur en panne < 8 min | 1 min 54 s (le site reste disponible) |
| Restauration de la base depuis un snapshot | 8 min 42 s |
| Budget < 30 $ | voir [docs/rapport-couts.md](docs/rapport-couts.md) |
| CPU cible 60 % | politique de mise à l'échelle (target tracking) |
| SSH uniquement via la NAT, IP en /32 | voir [docs/securite.md](docs/securite.md) |
| Snapshot avant destruction | automatique dans `destroy.sh` |

## Règles de travail

- Infrastructure uniquement par Terraform, jamais par clic dans la console.
- Une branche par tâche, une Pull Request, puis fusion dans `main`.
- Aucun secret dans Git (`.pem`, `backend.hcl`, `*.tfstate` sont ignorés).
- Détruire l'infrastructure à la fin de chaque session pour protéger le crédit.

## Documentation

- [Rapport de coûts](docs/rapport-couts.md)
- [Sécurité](docs/securite.md)
- Journaux : `docs/journal-destructions.md`, `docs/journal-pannes.md`, `docs/journal-couts.md`