
# --------------------------------------------------
# ELASTICACHE SUBNET GROUP
# --------------------------------------------------

resource "aws_elasticache_subnet_group" "redis" {
  name        = "${var.common_tags["Project"]}-redis-subnet-group"
  description = "Private subnet group for StartTech Redis"

  subnet_ids = var.private_subnet_ids

  tags = merge(var.common_tags, {
    Name = "${var.common_tags["Project"]}-redis-subnet-group"
  })
}


# --------------------------------------------------
# ELASTICACHE REDIS SECURITY GROUP
# --------------------------------------------------

resource "aws_security_group" "redis" {
  name        = "${var.common_tags["Project"]}-redis-sg"
  description = "Security group for ElastiCache Redis"
  vpc_id      = var.vpc_id

  tags = merge(var.common_tags, {
    Name = "${var.common_tags["Project"]}-redis-sg"
  })
}


# --------------------------------------------------
# REDIS INGRESS RULE
# --------------------------------------------------

resource "aws_vpc_security_group_ingress_rule" "redis_from_eks" {
  security_group_id = aws_security_group.redis.id

  description                  = "Allow Redis traffic from EKS worker nodes"
  referenced_security_group_id = var.eks_nodes_security_group_id

  ip_protocol = "tcp"
  from_port   = 6379
  to_port     = 6379
}


# --------------------------------------------------
# ELASTICACHE REDIS
# --------------------------------------------------

resource "aws_elasticache_replication_group" "redis" {
  replication_group_id = "${var.common_tags["Project"]}-redis"
  description          = "StartTech Redis cache"

  engine             = "redis"
  node_type          = "cache.t3.micro"
  num_cache_clusters = 1

  parameter_group_name = "default.redis7"
  port                 = 6379

  subnet_group_name = aws_elasticache_subnet_group.redis.name
  security_group_ids = [
    aws_security_group.redis.id
  ]

  at_rest_encryption_enabled = true

  tags = merge(var.common_tags, {
    Name = "${var.common_tags["Project"]}-redis"
  })
}