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
  region = "us-east-1"

  default_tags {
    tags = local.tags
  }
}

module "reseau" {
  source      = "./modules/reseau"
  admin_cidrs = var.admin_cidrs
  tags        = local.tags
}