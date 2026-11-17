terraform {
  required_version = ">= 1.5.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = "us-east-1"
}

module "reseau" {
  source      = "./modules/reseau"
  admin_cidrs = var.admin_cidrs
}

module "calcul" {
  source      = "./modules/calcul"
  subnet_id   = module.reseau.private_app_subnet_a_id
  sg_app_id   = module.reseau.sg_app_id
}