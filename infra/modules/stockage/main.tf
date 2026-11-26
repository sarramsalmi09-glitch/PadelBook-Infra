data "aws_caller_identity" "me" {}

locals {
  bucket_name = "padelbook-app-${data.aws_caller_identity.me.account_id}"
}

# On génère le fichier JSON de chiffrement en local pour éviter les bugs de guillemets Windows
resource "local_file" "encryption_json" {
  content = jsonencode({
    Rules = [
      {
        ApplyServerSideEncryptionByDefault = {
          SSEAlgorithm = "AES256"
        }
      }
    ]
  })
  filename = "${path.module}/encryption.json"
}

resource "null_resource" "create_bucket" {
  triggers = {
    bucket_name = local.bucket_name
  }

  provisioner "local-exec" {
    command = "aws s3api create-bucket --bucket ${self.triggers.bucket_name} --region us-east-1 || true"
  }

  provisioner "local-exec" {
    command = "aws s3api put-public-access-block --bucket ${self.triggers.bucket_name} --public-access-block-configuration BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true"
  }

  # On utilise le fichier généré juste au-dessus
  provisioner "local-exec" {
    command = "aws s3api put-bucket-encryption --bucket ${self.triggers.bucket_name} --server-side-encryption-configuration file://${path.module}/encryption.json"
  }

  provisioner "local-exec" {
    command = "aws s3api put-bucket-versioning --bucket ${self.triggers.bucket_name} --versioning-configuration Status=Enabled"
  }
}