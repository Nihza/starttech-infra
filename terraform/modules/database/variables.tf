
# --------------------------------------------------
# ELASTICACHE REDIS VARIABLES
# --------------------------------------------------

variable "vpc_id" {
  description = "VPC ID where ElastiCache will be deployed"
  type        = string
}

variable "private_subnet_ids" {
  description = "Private subnet IDs for the Redis subnet group"
  type        = list(string)
}

variable "eks_nodes_security_group_id" {
  description = "Security group ID of the EKS worker nodes"
  type        = string
}

variable "common_tags" {
  description = "Common tags applied to database resources"
  type        = map(string)
}
