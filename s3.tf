# Generate UUID for unique S3 bucket name
resource "random_uuid" "images" {}

# S3 Bucket for storing product images
resource "aws_s3_bucket" "images" {
  bucket        = random_uuid.images.result
  force_destroy = true

  tags = {
    Name        = "webapp-images-bucket"
    Environment = var.environment
  }
}

# Block all public access to the S3 bucket
resource "aws_s3_bucket_public_access_block" "images" {
  bucket                  = aws_s3_bucket.images.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Enable default encryption for S3 bucket using SSE-S3
resource "aws_s3_bucket_server_side_encryption_configuration" "images" {
  bucket = aws_s3_bucket.images.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
    bucket_key_enabled = true
  }
}

# Lifecycle policy to transition objects to STANDARD_IA after 30 days
resource "aws_s3_bucket_lifecycle_configuration" "images" {
  bucket = aws_s3_bucket.images.id

  rule {
    id     = "transition-to-ia-30d"
    status = "Enabled"

    filter {}

    transition {
      days          = 30
      storage_class = "STANDARD_IA"
    }
  }
}

# Enable versioning (optional but recommended)
resource "aws_s3_bucket_versioning" "images" {
  bucket = aws_s3_bucket.images.id

  versioning_configuration {
    status = "Disabled"
  }
}

# Output the S3 bucket name
output "images_bucket_name" {
  description = "S3 bucket name for product images"
  value       = aws_s3_bucket.images.bucket
}

# Output the S3 bucket ARN
output "images_bucket_arn" {
  description = "S3 bucket ARN for IAM policy configuration"
  value       = aws_s3_bucket.images.arn
}