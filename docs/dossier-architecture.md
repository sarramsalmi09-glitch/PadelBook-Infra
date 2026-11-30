# Dossier d'architecture : PadelBook (partie deploiement)

## 1. Vue d'ensemble

Infrastructure en 3 niveaux sur AWS (Learner Lab, us-east-1), creee uniquement avec Terraform, repartie sur 2 zones de disponibilite.

    Internet
       |
       v
    [ ALB public ]  <- controle de sante sur /health (toutes les 15 s)
       |        |
       v        v
    [ Serveur 1a ]   [ Serveur 1b ]  <- Auto Scaling Group (2 a 3 serveurs, sous-reseaux prives "application")
       Nginx + API Flask (gunicorn)
       |        |
       +---+----+
           v
     [ RDS MySQL ]  <- sous-reseau prive "donnees"

    [ Instance NAT ] (sous-reseau public) : sortie internet des serveurs prives et point d'entree SSH
    [ Bucket S3 ]    : archives de l'application (releases/) et fichier secret de la base (secrets/db.env)
    [ CloudWatch ]   : tableau de bord, 3 alarmes, logs Nginx

## 2. Composants

| Composant | Role |
|---|---|
| VPC, sous-reseaux public / application / donnees | isoler les niveaux, 2 zones |
| Instance NAT | sortie internet des serveurs prives, acces SSH |
| ALB + groupe cible | repartir le trafic, ne garder que les serveurs sains |
| Auto Scaling Group + modele de lancement | 2 serveurs minimum, 3 maximum, mise a l'echelle a 60 % de CPU |
| RDS MySQL (db.t3.micro) | donnees des reservations |
| Bucket S3 | archives versionnees de l'application et secret de la base |
| CloudWatch | tableau de bord `padelbook`, 3 alarmes, logs Nginx |

## 3. Decisions techniques

| Decision | Raison |
|---|---|
| Terraform (modules reseau, donnees, stockage, supervision) | infrastructure reproductible, versionnee dans Git |
| Etat Terraform sur S3 avec verrou | eviter deux modifications en meme temps |
| ASG sur 2 zones | un serveur ou une zone peut tomber sans arreter le site |
| Controle de sante sur /health, 503 tant que l'application n'est pas prete | un serveur ne recoit du trafic qu'une fois operationnel |
| Archive versionnee dans S3 + `releases/current` | deploiement reproductible, retour en arriere possible |
| Remplacement progressif des serveurs (`scripts/deploy.sh`) | mise a jour sans coupure |
| Mot de passe de la base genere par Terraform, stocke dans S3 | aucun secret dans Git |
| SSH uniquement via l'instance NAT, limite a une IP en /32 | reduire la surface d'attaque |
| Destruction de l'infrastructure a la fin de chaque session | rester sous le budget de 30 $ |

## 4. Limites connues

| Limite | Raison | Amelioration possible |
|---|---|---|
| Base RDS dans une seule zone | cout | `multi_az = true` en production |
| Une seule instance NAT | cout | une NAT par zone ou une NAT Gateway |
| `StartInstanceRefresh` interdit | restriction du Learner Lab | Instance Refresh sur un compte standard |
| Bucket S3 non detruit par `terraform destroy` | contournement des restrictions du Learner Lab | suppression a la main en fin de projet |
| Pas de HTTPS | pas de nom de domaine | certificat ACM et listener 443 |

## 5. Procedure d'exploitation

Tous les scripts se lancent depuis la racine du depot, dans Git Bash. Les identifiants AWS du Learner Lab doivent etre colles dans `~/.aws/credentials` au debut de chaque session.

| Besoin | Commande |
|---|---|
| Creer l'infrastructure | `bash scripts/apply.sh` |
| Verifier que le site repond dans les 2 zones | `bash scripts/verifier.sh` |
| Publier une nouvelle version de l'application | `bash scripts/deploy.sh` |
| Tester l'API | `bash scripts/test-api.sh` |
| Tester la panne d'un serveur | `bash scripts/test-panne.sh` |
| Tester 50 reservations simultanees | `bash scripts/charge-reservations.sh` |
| Detruire l'infrastructure (avec snapshot) | `bash scripts/destroy.sh` |

Regle : `destroy` a la fin de chaque session, puis noter le credit consomme dans `docs/journal-couts.md`.

## 6. Objectifs et resultats

Voir `docs/resultats-l7.md` (mesures), `docs/rapport-incident.md` (incident) et `docs/rapport-couts.md` (couts).
