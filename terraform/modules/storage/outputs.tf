# --------------------------------------------------
# S3 FRONTEND BUCKET OUTPUTS
# --------------------------------------------------

output "frontend_bucket_id" {
  description = "ID of the S3 frontend bucket"
  value       = aws_s3_bucket.frontend.id
}

output "frontend_bucket_arn" {
  description = "ARN of the S3 frontend bucket"
  value       = aws_s3_bucket.frontend.arn
}

output "frontend_bucket_domain_name" {
  description = "Regional domain name of the S3 frontend bucket"
  value       = aws_s3_bucket.frontend.bucket_regional_domain_name
}


# --------------------------------------------------
# ECR BACKEND REPOSITORY OUTPUTS
# --------------------------------------------------

output "backend_repository_name" {
  description = "Name of the ECR backend repository"
  value       = aws_ecr_repository.backend.name
}

output "backend_repository_url" {
  description = "URL of the ECR backend repository"
  value       = aws_ecr_repository.backend.repository_url
}

output "backend_repository_arn" {
  description = "ARN of the ECR backend repository"
  value       = aws_ecr_repository.backend.arn
}


