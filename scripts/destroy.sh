#!/bin/bash
set -e
cd "$(dirname "$0")/../infra"
echo "⚠️  Destruction de l'infrastructure PadelBook..."
terraform destroy -var-file="env/dev.tfvars" --auto-approve
echo "✅ Destruction terminée."