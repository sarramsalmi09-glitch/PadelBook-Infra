terraform {
  required_version = ">= 1.11.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 4.0" # Learner Lab : voir docs
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
    local = {
      source  = "hashicorp/local"
      version = ">= 2.5"
    }
    null = {
      source  = "hashicorp/null"
      version = ">= 3.2"
    }
  }

  backend "s3" {}
}

locals {
  tags = {
    Projet        = "padelbook"
    Groupe        = "ING-4-CIM"
    Environnement = "dev"
    Responsable   = "MSALMI Sarra"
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
  source         = "./modules/reseau"
  admin_cidrs    = var.admin_cidrs
  tags           = local.tags
  secrets_bucket = module.stockage.bucket_name
}

module "donnees" {
  source     = "./modules/donnees"
  subnet_ids = module.reseau.private_data_subnet_ids
  sg_db_id   = module.reseau.sg_db_id
}

module "stockage" {
  source = "./modules/stockage"
}

resource "aws_s3_object" "db_secret" {
  bucket                 = module.stockage.bucket_name
  key                    = "secrets/db.env"
  server_side_encryption = "AES256"
  content                = <<-EOT
    DB_HOST=${module.donnees.db_endpoint}
    DB_NAME=${module.donnees.db_name}
    DB_USER=padelbook_admin
    DB_PASSWORD=${module.donnees.db_password}
  EOT

  depends_on = [module.stockage]
}

module "supervision" {
  source         = "./modules/supervision"
  region         = var.region
  alb_arn_suffix = module.reseau.alb_arn_suffix
  tg_arn_suffix  = module.reseau.tg_arn_suffix
  asg_name       = module.reseau.asg_name
  db_identifier  = module.donnees.db_identifier
}