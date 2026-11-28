#!/usr/bin/env bash
# Deploie une nouvelle version : archive dans S3, puis renouvellement progressif
# des serveurs de l'Auto Scaling Group (instance refresh), sans interruption totale.
set -euo pipefail
export PYTHONIOENCODING=utf-8 PYTHONUTF8=1
cd "$(dirname "$0")/.."

AWS="$(command -v aws || echo '/c/Program Files/Amazon/AWSCLIV2/aws.exe')"
REGION=us-east-1
ASG=padelbook-asg

bash scripts/build-archive.sh

START=$(date +%s)
"$AWS" autoscaling start-instance-refresh --auto-scaling-group-name "$ASG" \
  --preferences MinHealthyPercentage=50,InstanceWarmup=120 --region "$REGION" >/dev/null
echo "Renouvellement des serveurs lance (un serveur apres l'autre)..."

while true; do
  T=$(( $(date +%s) - START ))
  LIGNE=$("$AWS" autoscaling describe-instance-refreshes --auto-scaling-group-name "$ASG" --region "$REGION" \
    --query "InstanceRefreshes[0].[Status,PercentageComplete]" --output text | tr -d '\r')
  echo "  ${T}s   $LIGNE"
  case "$LIGNE" in
    Successful*) echo; echo "Deploiement termine en $(( T / 60 )) min $(( T % 60 )) s."
                 echo "$(date -u +%FT%TZ) | deploy | $T s" >> docs/journal-destructions.md; break ;;
    Failed*|Cancelled*|Cancelling*) echo "Le renouvellement a echoue : voir la console EC2, Auto Scaling, onglet Instance refresh."; exit 1 ;;
  esac
  [ "$T" -gt 1500 ] && { echo "Plus de 25 minutes : voir le guide."; exit 1; }
  sleep 15
done
