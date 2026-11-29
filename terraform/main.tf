
terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region  = var.aws_region
  profile = "terraform-admin"
}


module "networking" {
  source = "./modules/networking"

  vpc_cidr        = var.vpc_cidr
  public_subnets  = var.public_subnets
  private_subnets = var.private_subnets

  common_tags = local.common_tags

}

module "eks" {
  source = "./modules/eks"

  cluster_name       = var.cluster_name
  kubernetes_version = var.kubernetes_version

  private_subnet_ids = module.networking.private_subnet_ids

  eks_nodes_security_group_id = module.networking.eks_nodes_security_group_id

  cluster_endpoint_public_access_cidrs = var.cluster_endpoint_public_access_cidrs

  common_tags = local.common_tags
}

resource "aws_security_group_rule" "eks_nodes_webhook" {
  type        = "ingress"
  description = "Allow EKS control plane to reach AWS Load Balancer Controller webhook"
  from_port   = 9443
  to_port     = 9443
  protocol    = "tcp"

  security_group_id        = module.networking.eks_nodes_security_group_id
  source_security_group_id = module.eks.cluster_security_group_id
}

module "storage" {
  source = "./modules/storage"

  common_tags = local.common_tags
}


module "cdn" {
  source = "./modules/cdn"

  frontend_bucket_domain_name = module.storage.frontend_bucket_domain_name
  alb_domain_name             = var.alb_domain_name

  common_tags = local.common_tags
}



resource "aws_s3_bucket_policy" "frontend" {
  bucket = module.storage.frontend_bucket_id

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Sid    = "AllowCloudFrontServicePrincipalReadOnly"
        Effect = "Allow"

        Principal = {
          Service = "cloudfront.amazonaws.com"
        }

        Action = [
          "s3:GetObject"
        ]

        Resource = "${module.storage.frontend_bucket_arn}/*"

        Condition = {
          StringEquals = {
            "AWS:SourceArn" = module.cdn.distribution_arn
          }
        }
      }
    ]
  })
}


module "database" {
  source = "./modules/database"

  vpc_id                      = module.networking.vpc_id
  private_subnet_ids          = module.networking.private_subnet_ids
  eks_nodes_security_group_id = module.networking.eks_nodes_security_group_id

  common_tags = local.common_tags
}


module "iam" {
  source = "./modules/iam"

  github_repository = "Nihza/starttech-application"
  github_branch     = "main"

  frontend_bucket_arn = module.storage.frontend_bucket_arn

  cloudfront_distribution_arn = module.cdn.distribution_arn

  eks_cluster_name = module.eks.cluster_name

  ecr_repository_arn = module.storage.backend_repository_arn

  github_oidc_subject = var.github_oidc_subject

  terraform_github_oidc_subject = var.terraform_github_oidc_subject

  terraform_state_bucket_arn = var.terraform_state_bucket_arn

  common_tags = local.common_tags
}



module "runner" {
  source = "./modules/runner"

  vpc_id = module.networking.vpc_id

  private_subnet_id = module.networking.private_subnet_ids[0]

  eks_cluster_security_group_id = module.eks.cluster_security_group_id

  instance_type = "t3.small"

  kubernetes_version = var.kubernetes_version

  github_runner_secret_arn = "arn:aws:secretsmanager:us-east-1:252556588618:secret:starttech/github-runner-app-cHzeab"

  common_tags = local.common_tags
}


