
variable "vpc_id" {
  description = "ID of the VPC where the runner will be deployed"
  type        = string
}

variable "private_subnet_id" {
  description = "Private subnet where the runner EC2 instance will be deployed"
  type        = string
}

variable "eks_cluster_security_group_id" {
  description = "Security group ID of the EKS cluster"
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type for the GitHub Actions runner"
  type        = string
  default     = "t3.small"
}

variable "common_tags" {
  description = "Common resource tags"
  type        = map(string)
  default     = {}
}

variable "kubernetes_version" {
  description = "Kubernetes version used by the EKS cluster"
  type        = string
}

variable "github_runner_secret_arn" {
  description = "ARN of the GitHub App credentials in AWS Secrets Manager"
  type        = string
}

variable "kubectl_version" {
  description = "Kubectl version installed on the GitHub Actions runner"
  type        = string
  default     = "1.34"
}