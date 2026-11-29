# --------------------------------------------------
# DATA SOURCES
# --------------------------------------------------

data "aws_caller_identity" "current" {}


# --------------------------------------------------
# S3 FRONTEND BUCKET
# --------------------------------------------------

resource "aws_s3_bucket" "frontend" {
  bucket = "${var.common_tags["Project"]}-frontend-bucket-${data.aws_caller_identity.current.account_id}"

  tags = merge(var.common_tags, {
    Name = "${var.common_tags["Project"]}-frontend-bucket"
  })
}

resource "aws_s3_bucket_public_access_block" "frontend" {
  bucket = aws_s3_bucket.frontend.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}


# --------------------------------------------------
# ECR BACKEND REPOSITORY
# --------------------------------------------------

resource "aws_ecr_repository" "backend" {
  name                 = "${var.common_tags["Project"]}-backend-api"
  image_tag_mutability = "IMMUTABLE"

  image_scanning_configuration {
    scan_on_push = true
  }

  tags = merge(var.common_tags, {
    Name = "${var.common_tags["Project"]}-backend-api"
  })
}