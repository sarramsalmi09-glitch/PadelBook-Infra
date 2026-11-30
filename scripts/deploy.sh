#!/usr/bin/env bash
# Deploie une nouvelle version : archive dans S3, puis remplacement PROGRESSIF des serveurs
# (un serveur a la fois : le site reste disponible pendant tout le deploiement).
# Remarque : le Learner Lab interdit autoscaling:StartInstanceRefresh (politique SCP).
# On fait donc a la main le meme travail : supprimer un serveur, attendre que l'ASG en recree
# un nouveau qui devient sain dans l'ALB (il installe alors la derniere archive de S3), puis passer au suivant.
set -euo pipefail
export PYTHONIOENCODING=utf-8 PYTHONUTF8=1
cd "$(dirname "$0")/.."

AWS="$(command -v aws || echo '/c/Program Files/Amazon/AWSCLIV2/aws.exe')"
REGION=us-east-1
ASG=padelbook-asg

bash scripts/build-archive.sh

TG=$("$AWS" autoscaling describe-auto-scaling-groups --auto-scaling-group-names "$ASG" --region "$REGION" \
  --query "AutoScalingGroups[0].TargetGroupARNs[0]" --output text | tr -d '\r')
ANCIENS=$("$AWS" autoscaling describe-auto-scaling-groups --auto-scaling-group-names "$ASG" --region "$REGION" \
  --query "AutoScalingGroups[0].Instances[?LifecycleState=='InService'].InstanceId" --output text | tr -d '\r')

START=$(date +%s)
for ID in $ANCIENS; do
  echo
  echo "Remplacement du serveur $ID ..."
  "$AWS" ec2 terminate-instances --instance-ids "$ID" --region "$REGION" >/dev/null
  while true; do
    T=$(( $(date +%s) - START ))
    N=$("$AWS" elbv2 describe-target-health --target-group-arn "$TG" --region "$REGION" \
      --query "length(TargetHealthDescriptions[?TargetHealth.State=='healthy' && Target.Id!='$ID'])" --output text | tr -d '\r')
    echo "  ${T}s   serveurs sains (sans $ID) : $N / 2"
    [ "$N" -ge 2 ] && break
    [ "$T" -gt 1800 ] && { echo "Plus de 30 minutes : voir la console EC2 et l'ALB."; exit 1; }
    sleep 15
  done
done

T=$(( $(date +%s) - START ))
echo
echo "Deploiement termine en $(( T / 60 )) min $(( T % 60 )) s (2 serveurs remplaces, un a la fois)."
echo "$(date -u +%FT%TZ) | deploy | $T s" >> docs/journal-destructions.md
