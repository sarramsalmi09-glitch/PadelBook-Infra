#!/usr/bin/env bash
# Fabrique l'archive de l'application (dossier app/) et l'envoie dans S3.
# Ne touche pas aux serveurs : voir deploy.sh pour renouveler les serveurs.
set -euo pipefail
export PYTHONIOENCODING=utf-8 PYTHONUTF8=1
cd "$(dirname "$0")/.."

AWS="$(command -v aws || echo '/c/Program Files/Amazon/AWSCLIV2/aws.exe')"
REGION=us-east-1
ACCOUNT=$("$AWS" sts get-caller-identity --query Account --output text | tr -d '\r')
BUCKET="padelbook-app-$ACCOUNT"
VERSION=$(date -u +%Y%m%d-%H%M%S)
ARCHIVE="padelbook-$VERSION.tar.gz"

[ -f app/api/app.py ] || { echo "app/api/app.py introuvable : lancez ce script depuis le projet."; exit 1; }
"$AWS" s3api head-bucket --bucket "$BUCKET" --region "$REGION" >/dev/null 2>&1 \
  || { echo "Le bucket $BUCKET n'existe pas encore : lancez d'abord  bash scripts/apply.sh"; exit 1; }

mkdir -p build
tar czf "build/$ARCHIVE" --exclude=__pycache__ -C app .
echo "Archive fabriquee : build/$ARCHIVE"

"$AWS" s3 cp "build/$ARCHIVE" "s3://$BUCKET/releases/$ARCHIVE" --region "$REGION" --only-show-errors
printf '%s' "$ARCHIVE" > build/current
"$AWS" s3 cp build/current "s3://$BUCKET/releases/current" --region "$REGION" --only-show-errors

echo "Version publiee dans S3 : $ARCHIVE"
echo "$(date -u +%FT%TZ) | archive | $ARCHIVE" >> docs/journal-destructions.md
