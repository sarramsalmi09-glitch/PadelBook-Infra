# PadelBook : infrastructure AWS 3-tiers

Projet ING-4-CIM. Reservation de terrains de padel sur AWS Academy Learner Lab (us-east-1).
Groupe : MSALMI Sarra, BARAKET Chaima, HAGGUI Maram, HDHILI Molka.

## Ce qui est deploye
- L3 : VPC, 6 sous-reseaux, Internet Gateway, groupes de securite, NAT instance.
- L4 : ALB, Launch Template, Auto Scaling Group (min 2, max 3, CPU 60 %).
- L5 : RDS MySQL prive, sauvegardes, bucket S3 (en cours).

Le front est decrit dans `README-frontend.md`.

## Prerequis
Git Bash, Git, Terraform 1.11 ou plus, AWS CLI.

## 1. Identifiants AWS (a chaque seance)
1. AWS Academy : Start Lab, AWS Details, Show.
2. Copier les 3 valeurs dans `~/.aws/credentials`.
3. Verifier : `aws sts get-caller-identity`

## 2. Premiere fois seulement
```bash
bash scripts/bootstrap-state.sh