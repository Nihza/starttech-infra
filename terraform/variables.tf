
variable "aws_region" {
  description = "AWS deployment region"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Project identifier"
  type        = string
  default     = "starttech"
}


variable "environment" {
  description = "Deployment environment"
  type        = string
  default     = "dev"
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnets" {
  description = "Public subnet CIDR blocks"
  type        = list(string)
  default     = ["10.0.1.0/24", "10.0.2.0/24"]
}

variable "private_subnets" {
  description = "Private subnet CIDR blocks"
  type        = list(string)
  default     = ["10.0.11.0/24", "10.0.12.0/24"]
}

variable "cluster_name" {
  description = "EKS cluster name"
  type        = string
  default     = "starttech-cluster"
}

variable "kubernetes_version" {
  description = "EKS Kubernetes version"
  type        = string
  default     = "1.36"
}

variable "cluster_endpoint_public_access_cidrs" {
  description = "CIDR blocks allowed to access the public EKS API endpoint"
  type        = list(string)
  default     = ["102.88.166.196/32"]
}

variable "alb_domain_name" {
  description = "DNS name of the Application Load Balancer created by the AWS Load Balancer Controller"
  type        = string
  default     = null
  nullable    = true
}



variable "github_oidc_subject" {
  description = "GitHub Actions OIDC subject allowed to assume the deployment role"
  type        = string
}


variable "terraform_github_oidc_subject" {
  description = "GitHub OIDC subject allowed to deploy infrastructure"
  type        = string
}

variable "terraform_state_bucket_arn" {
  description = "ARN of the S3 bucket storing Terraform remote state"
  type        = string
}