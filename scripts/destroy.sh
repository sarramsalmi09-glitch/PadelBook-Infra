#!/usr/bin/env bash
# Detruit TOUTE l'infrastructure (a lancer en FIN DE CHAQUE SEANCE)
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
terraform destroy -input=false -auto-approve -var-file=env/dev.tfvars
END=$(date +%s)
echo "$(date -u +%FT%TZ) | destroy | $(( END-START )) s" >> ../docs/journal-destructions.md

echo
echo "== Verification des restes =="
EC2=$("$AWS" ec2 describe-instances --region us-east-1 \
  --filters "Name=tag:Projet,Values=padelbook" "Name=instance-state-name,Values=pending,running,stopping,stopped" \
  --query 'Reservations[].Instances[].InstanceId' --output text)
NATGW=$("$AWS" ec2 describe-nat-gateways --region us-east-1 \
  --filter "Name=tag:Projet,Values=padelbook" "Name=state,Values=available,pending" \
  --query 'NatGateways[].NatGatewayId' --output text)
ALB=$("$AWS" elbv2 describe-load-balancers --region us-east-1 \
  --query "LoadBalancers[?contains(LoadBalancerName,'padelbook')].LoadBalancerArn" --output text 2>/dev/null || true)
RDS=$("$AWS" rds describe-db-instances --region us-east-1 \
  --query "DBInstances[?contains(DBInstanceIdentifier,'padelbook')].DBInstanceIdentifier" --output text 2>/dev/null || true)

if [ -z "$EC2$NATGW$ALB$RDS" ]; then
  echo "OK : plus aucune instance EC2, NAT Gateway, ALB ni RDS PadelBook."
else
  echo "ATTENTION, il reste des ressources facturees :"
  echo "  EC2: $EC2  NATGW: $NATGW  ALB: $ALB  RDS: $RDS"
  exit 1
fi
echo "Notez maintenant le credit restant dans docs/journal-couts.md."