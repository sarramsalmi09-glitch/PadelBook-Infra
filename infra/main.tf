terraform {
  backend "s3" {
    bucket = "padelbook-tfstate-771246930529"
    key    = "padelbook/terraform.tfstate"
    region = "us-east-1"
  }

  required_version = ">= 1.5.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

# --- Phase 6A : Les étiquettes centralisées ---
locals {
  tags = {
    Projet        = "padelbook" # en minuscules (pour le script de nettoyage)
    Groupe        = "ING-4-CIM"
    Environnement = "dev"
    Responsable   = "Tarek"
    "GéréPar"     = "Terraform" # avec accent
  }
}

provider "aws" {
  region = "us-east-1"

  default_tags {
    tags = local.tags
  }
}

module "reseau" {
  source      = "./modules/reseau"
  admin_cidrs = var.admin_cidrs
  tags        = local.tags # On passe les étiquettes au réseau
}

module "calcul" {
  source    = "./modules/calcul"
  subnet_id = module.reseau.private_app_subnet_a_id
  sg_app_id = module.reseau.sg_app_id
  key_name  = "vockey"

  depends_on = [module.reseau]
}