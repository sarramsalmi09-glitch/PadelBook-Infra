data "aws_caller_identity" "me" {}

resource "aws_s3_bucket" "app" {
  bucket        = "padelbook-app-${data.aws_caller_identity.me.account_id}"
  force_destroy = true
  tags          = { Name = "padelbook-app" }

  # On ignore cette vérification car le Learner Lab la bloque
  lifecycle {
    ignore_changes = [
      object_lock_configuration,
    ]
  }
}

resource "aws_s3_bucket_versioning" "app" {
  bucket = aws_s3_bucket.app.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_public_access_block" "app" {
  bucket                  = aws_s3_bucket.app.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "app" {
  bucket = aws_s3_bucket.app.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}
