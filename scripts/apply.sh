#!/usr/bin/env bash
# Reconstruit TOUTE l'infrastructure avec une seule commande.
set -euo pipefail
cd "$(dirname "$0")/../infra"

# Chemin absolu vers AWS CLI pour Git Bash
AWS="$(command -v aws || echo '/c/Program Files/Amazon/AWSCLIV2/aws.exe')"

# Vérification de la session AWS
"$AWS" sts get-caller-identity >/dev/null || { echo "Identifiants AWS absents ou expires : voir README."; exit 1; }

# Vérification du fichier backend.hcl
[ -f backend.hcl ] || { echo "backend.hcl manquant : lancez d'abord  bash scripts/bootstrap-state.sh"; exit 1; }

START=$(date +%s)
terraform init -input=false -backend-config=backend.hcl
terraform apply -input=false -auto-approve -var-file=env/dev.tfvars
END=$(date +%s)

echo
echo "Infrastructure prete en $(( (END-START)/60 )) min $(( (END-START)%60 )) s."
echo "$(date -u +%FT%TZ) | apply | $(( END-START )) s" >> ../docs/journal-destructions.md
echo
echo "Adresse du site : http://$(terraform output -raw alb_dns_name)"
echo "Les serveurs mettent encore 2 a 4 minutes a devenir sains : lancez  bash scripts/verifier.sh"