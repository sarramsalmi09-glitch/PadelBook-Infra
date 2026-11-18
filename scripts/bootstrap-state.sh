#!/usr/bin/env bash
set -euo pipefail
REGION="us-east-1"
ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text)"
BUCKET="padelbook-tfstate-${ACCOUNT_ID}"

if aws s3api head-bucket --bucket "$BUCKET" 2>/dev/null; then
  echo "Le bucket $BUCKET existe deja : on verifie ses protections."
else
  aws s3api create-bucket --bucket "$BUCKET" --region "$REGION"
  echo "Bucket $BUCKET cree."
fi

aws s3api put-bucket-versioning --bucket "$BUCKET" --versioning-configuration Status=Enabled
aws s3api put-public-access-block --bucket "$BUCKET" \
  --public-access-block-configuration BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true
aws s3api put-bucket-encryption --bucket "$BUCKET" \
  --server-side-encryption-configuration '{"Rules":[{"ApplyServerSideEncryptionByDefault":{"SSEAlgorithm":"AES256"}}]}'
aws s3api put-bucket-tagging --bucket "$BUCKET" \
  --tagging 'TagSet=[{Key=Projet,Value=padelbook},{Key=Usage,Value=etat-terraform}]'

cat > "$(dirname "$0")/../infra/backend.hcl" <<EOF
bucket       = "$BUCKET"
key          = "padelbook/dev/terraform.tfstate"
region       = "$REGION"
use_lockfile = true
EOF
echo "infra/backend.hcl ecrit (il n'est pas commite). Prochaine etape : bash scripts/apply.sh"