output "vpc_id" {
  description = "ID of the deployed VPC"
  value       = module.networking.vpc_id
}

output "public_subnet_ids" {
  description = "IDs of public subnets"
  value       = module.networking.public_subnet_ids
}

output "private_subnet_ids" {
  description = "IDs of private subnets"
  value       = module.networking.private_subnet_ids
}

output "alb_security_group_id" {
  description = "ALB security group ID"
  value       = module.networking.alb_security_group_id
}

output "eks_nodes_security_group_id" {
  description = "EKS nodes security group ID"
  value       = module.networking.eks_nodes_security_group_id
}


output "eks_cluster_name" {
  description = "Name of the EKS cluster"
  value       = module.eks.cluster_name
}

output "eks_cluster_endpoint" {
  description = "Endpoint of the EKS Kubernetes API server"
  value       = module.eks.cluster_endpoint
}

output "eks_node_group_arn" {
  description = "ARN of the EKS managed node group"
  value       = module.eks.node_group_arn
}

output "eks_node_group_status" {
  description = "Status of the EKS managed node group"
  value       = module.eks.node_group_status
}

# --------------------------------------------------
# STORAGE OUTPUTS
# --------------------------------------------------

output "frontend_bucket_name" {
  description = "Name of the S3 frontend bucket"
  value       = module.storage.frontend_bucket_id
}

output "frontend_bucket_arn" {
  description = "ARN of the S3 frontend bucket"
  value       = module.storage.frontend_bucket_arn
}

output "frontend_bucket_domain_name" {
  description = "Regional domain name of the S3 frontend bucket"
  value       = module.storage.frontend_bucket_domain_name
}

output "backend_ecr_repository_name" {
  description = "Name of the ECR backend repository"
  value       = module.storage.backend_repository_name
}

output "backend_ecr_repository_url" {
  description = "URL of the ECR backend repository"
  value       = module.storage.backend_repository_url
}

output "backend_ecr_repository_arn" {
  description = "ARN of the ECR backend repository"
  value       = module.storage.backend_repository_arn
}




# --------------------------------------------------
# CLOUDFRONT OUTPUTS
# --------------------------------------------------

output "cloudfront_distribution_id" {
  description = "ID of the CloudFront distribution"
  value       = module.cdn.distribution_id
}

output "cloudfront_distribution_arn" {
  description = "ARN of the CloudFront distribution"
  value       = module.cdn.distribution_arn
}

output "cloudfront_domain_name" {
  description = "Public domain name of the CloudFront distribution"
  value       = module.cdn.distribution_domain_name
}

output "cloudfront_hosted_zone_id" {
  description = "Route 53 hosted zone ID for the CloudFront distribution"
  value       = module.cdn.distribution_hosted_zone_id
}


# --------------------------------------------------
# REDIS OUTPUTS
# --------------------------------------------------

output "redis_endpoint" {
  description = "Primary endpoint address of the Redis cluster"
  value       = module.database.redis_endpoint
}

output "redis_port" {
  description = "Port used by the Redis cluster"
  value       = module.database.redis_port
}

output "redis_replication_group_id" {
  description = "ID of the Redis replication group"
  value       = module.database.redis_replication_group_id
}

output "redis_security_group_id" {
  description = "Security group ID attached to Redis"
  value       = module.database.redis_security_group_id
}


output "github_actions_role_arn" {
  description = "IAM role ARN used by GitHub Actions"
  value       = module.iam.github_actions_role_arn
}

output "runner_instance_id" {
  description = "GitHub Actions runner EC2 instance ID"
  value       = module.runner.runner_instance_id
}

output "runner_private_ip" {
  description = "Private IP address of the GitHub Actions runner"
  value       = module.runner.runner_private_ip
}

output "runner_subnet_id" {
  description = "Private subnet hosting the GitHub Actions runner"
  value       = module.runner.runner_subnet_id
}

output "runner_security_group_id" {
  description = "Security group ID attached to the GitHub Actions runner"
  value       = module.runner.runner_security_group_id
}