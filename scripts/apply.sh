#!/bin/bash
set -e
cd "$(dirname "$0")/../infra"
echo "🚀 Déploiement de l'infrastructure PadelBook..."
terraform init
terraform apply -var-file="env/dev.tfvars" --auto-approve
echo "✅ Déploiement terminé."s