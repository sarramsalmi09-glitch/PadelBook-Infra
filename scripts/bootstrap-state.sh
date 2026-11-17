#!/bin/bash
BUCKET_NAME="padelbook-tfstate-771246930529"
REGION="us-east-1"
echo "Création du bucket $BUCKET_NAME..."
aws s3api create-bucket --bucket "$BUCKET_NAME" --region "$REGION"
aws s3api put-bucket-versioning --bucket "$BUCKET_NAME" --versioning-configuration Status=Enabled
echo "✅ Bucket S3 prêt."