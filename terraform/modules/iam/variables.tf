
variable "common_tags" {
  description = "Common resource tags"
  type        = map(string)
}

variable "github_repository" {
  description = "GitHub repository allowed to assume the IAM role"
  type        = string
}

variable "github_branch" {
  description = "GitHub branch allowed to assume the IAM role"
  type        = string
  default     = "main"
}

variable "frontend_bucket_arn" {
  description = "ARN of the frontend S3 bucket"
  type        = string
}

variable "cloudfront_distribution_arn" {
  description = "ARN of the CloudFront distribution"
  type        = string
}

variable "eks_cluster_name" {
  description = "Name of the EKS cluster"
  type        = string
}


variable "ecr_repository_arn" {
  description = "ARN of the backend ECR repository"
  type        = string
}

variable "github_oidc_subject" {
  description = "Expected GitHub Actions OIDC subject"
  type        = string
}

variable "terraform_github_oidc_subject" {
  description = "Expected GitHub OIDC subject for Terraform infrastructure deployment"
  type        = string
}

variable "terraform_state_bucket_arn" {
  description = "ARN of the S3 bucket storing Terraform remote state"
  type        = string
}