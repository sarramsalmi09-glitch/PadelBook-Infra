#!/usr/bin/env bash
# Lance une commande sur les serveurs prives (SSH via la NAT).
# Usage : bash scripts/ssh-app.sh un|tous "commande"
set -euo pipefail
cd "$(dirname "$0")/../infra"
AWS="$(command -v aws || echo '/c/Program Files/Amazon/AWSCLIV2/aws.exe')"
KEY="${PEM:-$HOME/.ssh/labsuser.pem}"
[ -f "$KEY" ] || { echo "Cle introuvable : $KEY"; exit 1; }

MODE="$1"
CMD="$2"
NAT=$(terraform output -raw nat_public_ip)
ASG=$(terraform output -raw asg_name)
IPS=$("$AWS" ec2 describe-instances --region us-east-1 \
  --filters "Name=tag:aws:autoscaling:groupName,Values=$ASG" "Name=instance-state-name,Values=running" \
  --query 'Reservations[].Instances[].PrivateIpAddress' --output text)

OPTS="-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR"
for IP in $IPS; do
  echo "== serveur $IP"
  ssh -i "$KEY" $OPTS \
    -o ProxyCommand="ssh -i $KEY $OPTS -W %h:%p ec2-user@$NAT" \
    "ec2-user@$IP" "$CMD"
  if [ "$MODE" = "un" ]; then break; fi
done