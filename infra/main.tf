terraform {
  required_version = ">= 1.11.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  # L'etat est stocke dans S3. Les valeurs sont dans infra/backend.hcl.
  backend "s3" {}
}

locals {
  tags = {
    Projet        = "padelbook"
    Groupe        = "ING-4-CIM"
    Environnement = "dev"
    Responsable   = "Tarek"
    "GéréPar"     = "Terraform"
  }
}

provider "aws" {
  region = var.region

  default_tags {
    tags = local.tags
  }
}

module "reseau" {
  source      = "./modules/reseau"
  admin_cidrs = var.admin_cidrs
  tags        = local.tags
}