#!/usr/bin/env bash
# Demonstration de restauration : dernier snapshot -> NOUVELLE base -> verification -> suppression.
# A lancer quand l'infrastructure est construite (apply.sh).
set -euo pipefail
cd "$(dirname "$0")/.."
AWS="$(command -v aws || echo '/c/Program Files/Amazon/AWSCLIV2/aws.exe')"
R=us-east-1
NEW=padelbook-db-restore

# Quoi qu'il arrive, on supprime la base de test a la fin (sinon terraform destroy bloque)
nettoyer() {
  echo
  echo "== Suppression de la base de test =="
  "$AWS" rds delete-db-instance --db-instance-identifier $NEW --skip-final-snapshot --region $R >/dev/null 2>&1 || true
  "$AWS" rds wait db-instance-deleted --db-instance-identifier $NEW --region $R 2>/dev/null || true
  echo "Termine."
}
trap nettoyer EXIT

SNAP=$("$AWS" rds describe-db-snapshots --snapshot-type manual --region $R \
  --query "sort_by(DBSnapshots[?starts_with(DBSnapshotIdentifier,'padelbook-manuel-')],&SnapshotCreateTime)[-1].DBSnapshotIdentifier" --output text)
[ -n "$SNAP" ] && [ "$SNAP" != "None" ] || { echo "Aucun snapshot padelbook-manuel-* : lancez destroy.sh une fois."; exit 1; }

SG=$("$AWS" ec2 describe-security-groups --region $R --filters "Name=tag:Name,Values=sg-db" \
  --query 'SecurityGroups[0].GroupId' --output text)

echo "Snapshot utilise : $SNAP"
START=$(date +%s)
"$AWS" rds restore-db-instance-from-db-snapshot --region $R \
  --db-instance-identifier $NEW --db-snapshot-identifier "$SNAP" \
  --db-instance-class db.t3.micro --db-subnet-group-name padelbook-db-subnets \
  --vpc-security-group-ids "$SG" --no-publicly-accessible --no-multi-az \
  --tags Key=Projet,Value=padelbook >/dev/null
echo "Restauration en cours (5 a 10 minutes)..."
"$AWS" rds wait db-instance-available --db-instance-identifier $NEW --region $R
T=$(( $(date +%s) - START ))

ENDPOINT=$("$AWS" rds describe-db-instances --db-instance-identifier $NEW --region $R \
  --query 'DBInstances[0].Endpoint.Address' --output text)
echo "Base restauree en $(( T / 60 )) min $(( T % 60 )) s : $ENDPOINT"

# La base restauree garde l'ANCIEN mot de passe (celui du snapshot).
# L'infrastructure reconstruite en a genere un nouveau : on aligne la base restauree dessus.
BUCKET="padelbook-app-$("$AWS" sts get-caller-identity --query Account --output text)"
PW=$("$AWS" s3 cp "s3://$BUCKET/secrets/db.env" - | grep '^DB_PASSWORD=' | cut -d= -f2-)
"$AWS" rds modify-db-instance --db-instance-identifier $NEW --master-user-password "$PW" \
  --apply-immediately --region $R >/dev/null
echo "Mise a jour du mot de passe de la base restauree (1 a 2 minutes)..."
sleep 60
"$AWS" rds wait db-instance-available --db-instance-identifier $NEW --region $R

echo
echo "== Reservations retrouvees dans la base restauree =="
bash scripts/sql.sh "SELECT * FROM bookings;" "$ENDPOINT"

echo "$(date -u +%FT%TZ) | restauration | $SNAP | en ${T} s" >> docs/journal-destructions.md