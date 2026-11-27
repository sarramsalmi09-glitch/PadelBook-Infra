#!/usr/bin/env bash
# Lance une requete SQL sur la base, depuis un serveur prive (SSH via la NAT).
# Usage : bash scripts/sql.sh "SELECT * FROM bookings;" [adresse-de-la-base]
set -euo pipefail
cd "$(dirname "$0")/../infra"
AWS="$(command -v aws || echo '/c/Program Files/Amazon/AWSCLIV2/aws.exe')"
KEY="${PEM:-$HOME/.ssh/labsuser.pem}"
[ -f "$KEY" ] || { echo "Cle introuvable : $KEY"; exit 1; }

SQL="$1"
HOSTARG="${2:-}"

NAT=$(terraform output -raw nat_public_ip)
ASG=$(terraform output -raw asg_name)
APP=$("$AWS" ec2 describe-instances --region us-east-1 \
  --filters "Name=tag:aws:autoscaling:groupName,Values=$ASG" "Name=instance-state-name,Values=running" \
  --query 'Reservations[0].Instances[0].PrivateIpAddress' --output text)

OPTS="-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR"
REMOTE="sudo env HOSTX='$HOSTARG' bash -c '. /etc/padelbook/db.env; export MYSQL_PWD=\"\$DB_PASSWORD\"; mysql -t -h \"\${HOSTX:-\$DB_HOST}\" -u \"\$DB_USER\" \"\$DB_NAME\"'"

ssh -i "$KEY" $OPTS \
  -o ProxyCommand="ssh -i $KEY $OPTS -W %h:%p ec2-user@$NAT" \
  "ec2-user@$APP" "$REMOTE" <<< "$SQL"