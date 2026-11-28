#!/usr/bin/env bash
# Verifie que le site repond via l'ALB, montre la repartition entre les 2 serveurs,
# et prouve que les serveurs prives sont sortis sur Internet (via la NAT instance).
set -uo pipefail
cd "$(dirname "$0")/../infra"
export PYTHONIOENCODING=utf-8
export PYTHONUTF8=1

ALB=$(terraform output -raw alb_dns_name)
ASG=$(terraform output -raw asg_name)

echo "== 1. Attente de l'ALB (jusqu'a 8 minutes) : http://$ALB/health"
OK=0
for i in $(seq 1 48); do
  CODE=$(curl -s -o /dev/null -w "%{http_code}" --max-time 5 "http://$ALB/health")
  if [ "$CODE" = "200" ]; then OK=1; break; fi
  echo "   essai $i : HTTP $CODE (normal pendant les premieres minutes)"
  sleep 10
done
[ "$OK" = "1" ] || { echo "L'ALB ne repond pas : voir le guide, section Erreurs frequentes."; exit 1; }
echo "   OK : l'ALB repond 200."

echo
echo "== 2. Repartition de charge : 10 requetes (on doit voir 2 instances et 2 zones)"
for i in $(seq 1 10); do
  curl -s --max-time 5 "http://$ALB/" | tr '\n' ' ' | grep -o 'Instance : .*Zone : [a-z0-9-]*' | sed 's/<[^>]*>/ /g; s/&middot;/-/'
done

echo
echo "== 3. Preuve de la sortie Internet par la NAT (message ecrit par le serveur prive)"
ID=$(aws ec2 describe-instances --region us-east-1 \
  --filters "Name=tag:aws:autoscaling:groupName,Values=$ASG" "Name=instance-state-name,Values=running" \
  --query 'Reservations[0].Instances[0].InstanceId' --output text)
aws ec2 get-console-output --instance-id "$ID" --latest --region us-east-1 --output text \
  | grep "PADELBOOK-L4-OK" || echo "Pas encore de message (la console AWS a 1 a 3 minutes de retard) : relancez dans 1 minute."
  
echo
echo "== 4. Preuve de la connexion a la base (message ecrit par le serveur)"
aws ec2 get-console-output --instance-id "$ID" --latest --region us-east-1 --output text \
  | grep "PADELBOOK-L5-OK" || echo "Pas encore de message L5 (la base met 5 a 10 minutes) : relancez dans 2 minutes."