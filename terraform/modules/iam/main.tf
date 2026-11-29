
# --------------------------------------------------
# GITHUB ACTIONS OIDC PROVIDER
# --------------------------------------------------

resource "aws_iam_openid_connect_provider" "github" {
  url = "https://token.actions.githubusercontent.com"

  client_id_list = [
    "sts.amazonaws.com"
  ]

  tags = merge(var.common_tags, {
    Name = "${var.common_tags["Project"]}-github-oidc"
  })
}

# --------------------------------------------------
# GITHUB ACTIONS IAM ROLE
# --------------------------------------------------

resource "aws_iam_role" "github_actions" {
  name = "${var.common_tags["Project"]}-github-actions-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Effect = "Allow"

        Principal = {
          Federated = aws_iam_openid_connect_provider.github.arn
        }

        Action = "sts:AssumeRoleWithWebIdentity"

        Condition = {
          StringEquals = {
            "token.actions.githubusercontent.com:aud" = "sts.amazonaws.com"
            "token.actions.githubusercontent.com:sub" = var.github_oidc_subject
          }
        }
      }
    ]
  })

  tags = merge(var.common_tags, {
    Name = "${var.common_tags["Project"]}-github-actions-role"
  })
}

# --------------------------------------------------
# GITHUB ACTIONS PERMISSIONS POLICY
# --------------------------------------------------

resource "aws_iam_policy" "github_actions" {
  name        = "${var.common_tags["Project"]}-github-actions-policy"
  description = "Permissions for GitHub Actions to deploy StartTech"

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [

      # ECR authentication
      {
        Effect = "Allow"
        Action = [
          "ecr:GetAuthorizationToken"
        ]
        Resource = "*"
      },

      # ECR repository permissions
      {
        Effect = "Allow"
        Action = [
          "ecr:BatchCheckLayerAvailability",
          "ecr:InitiateLayerUpload",
          "ecr:UploadLayerPart",
          "ecr:CompleteLayerUpload",
          "ecr:PutImage",
          "ecr:BatchGetImage",
          "ecr:GetDownloadUrlForLayer"
        ]
        Resource = var.ecr_repository_arn
      },

      # EKS permissions
      {
        Effect = "Allow"
        Action = [
          "eks:DescribeCluster"
        ]
        Resource = "*"
      },

      # S3 frontend deployment
      {
        Effect = "Allow"
        Action = [
          "s3:ListBucket"
        ]
        Resource = var.frontend_bucket_arn
      },

      {
        Effect = "Allow"
        Action = [
          "s3:PutObject",
          "s3:DeleteObject"
        ]
        Resource = "${var.frontend_bucket_arn}/*"
      },

      # CloudFront invalidation
      {
        Effect = "Allow"
        Action = [
          "cloudfront:CreateInvalidation"
        ]
        Resource = var.cloudfront_distribution_arn
      }
    ]
  })

  tags = var.common_tags
}

# --------------------------------------------------
# ATTACH POLICY TO GITHUB ACTIONS ROLE
# --------------------------------------------------

resource "aws_iam_role_policy_attachment" "github_actions" {
  role       = aws_iam_role.github_actions.name
  policy_arn = aws_iam_policy.github_actions.arn
}

# --------------------------------------------------
# GITHUB ACTIONS EKS ACCESS ENTRY
# --------------------------------------------------

resource "aws_eks_access_entry" "github_actions" {
  cluster_name  = var.eks_cluster_name
  principal_arn = aws_iam_role.github_actions.arn
  type          = "STANDARD"
}

# --------------------------------------------------
# GITHUB ACTIONS EKS ACCESS POLICY
# --------------------------------------------------

resource "aws_eks_access_policy_association" "github_actions" {
  cluster_name  = var.eks_cluster_name
  principal_arn = aws_iam_role.github_actions.arn

  policy_arn = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSEditPolicy"

  access_scope {
    type = "namespace"

    namespaces = [
      "starttech"
    ]
  }

  depends_on = [
    aws_eks_access_entry.github_actions
  ]
}

# --------------------------------------------------
# TERRAFORM INFRASTRUCTURE GITHUB ACTIONS ROLE
# --------------------------------------------------

resource "aws_iam_role" "terraform_github_actions" {
  name = "${var.common_tags["Project"]}-terraform-github-actions-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Effect = "Allow"

        Principal = {
          Federated = aws_iam_openid_connect_provider.github.arn
        }

        Action = "sts:AssumeRoleWithWebIdentity"

        Condition = {
          StringEquals = {
            "token.actions.githubusercontent.com:aud" = "sts.amazonaws.com"
            "token.actions.githubusercontent.com:sub" = var.terraform_github_oidc_subject
          }
        }
      }
    ]
  })

  tags = merge(var.common_tags, {
    Name = "${var.common_tags["Project"]}-terraform-github-actions-role"
  })
}


# --------------------------------------------------
# TERRAFORM REMOTE STATE PERMISSIONS
# --------------------------------------------------

resource "aws_iam_policy" "terraform_state" {
  name        = "${var.common_tags["Project"]}-terraform-state-policy"
  description = "Permissions for GitHub Actions to access Terraform remote state"

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Effect = "Allow"

        Action = [
          "s3:ListBucket"
        ]

        Resource = var.terraform_state_bucket_arn

        Condition = {
          StringLike = {
            "s3:prefix" = [
              "starttech/dev/terraform.tfstate",
              "starttech/dev/terraform.tfstate.tflock"
            ]
          }
        }
      },
      {
        Effect = "Allow"

        Action = [
          "s3:GetObject",
          "s3:PutObject"
        ]

        Resource = [
          "${var.terraform_state_bucket_arn}/starttech/dev/terraform.tfstate",
          "${var.terraform_state_bucket_arn}/starttech/dev/terraform.tfstate.tflock"
        ]
      },
      {
        Effect = "Allow"

        Action = [
          "s3:DeleteObject"
        ]

        Resource = "${var.terraform_state_bucket_arn}/starttech/dev/terraform.tfstate.tflock"
      }
    ]
  })

  tags = var.common_tags
}

resource "aws_iam_role_policy_attachment" "terraform_state" {
  role       = aws_iam_role.terraform_github_actions.name
  policy_arn = aws_iam_policy.terraform_state.arn
}

# --------------------------------------------------
# TERRAFORM GITHUB ACTIONS - IAM PASS ROLE
# --------------------------------------------------


resource "aws_iam_policy" "terraform_pass_role" {
  name        = "${var.common_tags["Project"]}-terraform-pass-role-policy"
  description = "Allow Terraform GitHub Actions to pass only required service roles"

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Sid      = "PassEKSClusterRole"
        Effect   = "Allow"
        Action   = ["iam:PassRole"]
        Resource = "arn:aws:iam::*:role/${var.eks_cluster_name}-cluster-role"

        Condition = {
          StringEquals = {
            "iam:PassedToService" = "eks.amazonaws.com"
          }
        }
      },
      {
        Sid      = "PassEKSNodeRole"
        Effect   = "Allow"
        Action   = ["iam:PassRole"]
        Resource = "arn:aws:iam::*:role/${var.eks_cluster_name}-node-role"

        Condition = {
          StringEquals = {
            "iam:PassedToService" = "eks.amazonaws.com"
          }
        }
      },
      {
        Sid      = "PassLoadBalancerControllerRole"
        Effect   = "Allow"
        Action   = ["iam:PassRole"]
        Resource = "arn:aws:iam::*:role/${var.eks_cluster_name}-load-balancer-controller-role"

        Condition = {
          StringEquals = {
            "iam:PassedToService" = "pods.eks.amazonaws.com"
          }
        }
      },
      {
        Sid      = "PassGitHubRunnerRole"
        Effect   = "Allow"
        Action   = ["iam:PassRole"]
        Resource = "arn:aws:iam::*:role/${var.common_tags["Project"]}-github-runner-role"

        Condition = {
          StringEquals = {
            "iam:PassedToService" = "ec2.amazonaws.com"
          }
        }
      }
    ]
  })

  tags = var.common_tags
}
resource "aws_iam_role_policy_attachment" "terraform_pass_role" {
  role       = aws_iam_role.terraform_github_actions.name
  policy_arn = aws_iam_policy.terraform_pass_role.arn
}


# --------------------------------------------------
# TERRAFORM GITHUB ACTIONS - IAM MANAGEMENT
# --------------------------------------------------

resource "aws_iam_policy" "terraform_iam_management" {
  name        = "${var.common_tags["Project"]}-terraform-iam-management-policy"
  description = "Allow Terraform GitHub Actions to manage StartTech IAM resources"

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Sid    = "ManageStartTechRoles"
        Effect = "Allow"

        Action = [
          "iam:CreateRole",
          "iam:DeleteRole",
          "iam:GetRole",
          "iam:UpdateRole",
          "iam:UpdateAssumeRolePolicy",
          "iam:TagRole",
          "iam:UntagRole",
          "iam:ListRoleTags",
          "iam:AttachRolePolicy",
          "iam:DetachRolePolicy",
          "iam:ListAttachedRolePolicies",
          "iam:ListRolePolicies",
          "iam:GetRolePolicy",
          "iam:PutRolePolicy",
          "iam:DeleteRolePolicy"
        ]

        Resource = [
          "arn:aws:iam::252556588618:role/starttech-*"
        ]
      },
      {
        Sid    = "ManageStartTechPolicies"
        Effect = "Allow"

        Action = [
          "iam:CreatePolicy",
          "iam:DeletePolicy",
          "iam:GetPolicy",
          "iam:GetPolicyVersion",
          "iam:CreatePolicyVersion",
          "iam:DeletePolicyVersion",
          "iam:SetDefaultPolicyVersion",
          "iam:ListPolicyVersions",
          "iam:TagPolicy",
          "iam:UntagPolicy"
        ]

        Resource = [
          "arn:aws:iam::252556588618:policy/starttech-*"
        ]
      },
      {
        Sid    = "ManageStartTechInstanceProfiles"
        Effect = "Allow"

        Action = [
          "iam:CreateInstanceProfile",
          "iam:DeleteInstanceProfile",
          "iam:GetInstanceProfile",
          "iam:AddRoleToInstanceProfile",
          "iam:RemoveRoleFromInstanceProfile",
          "iam:TagInstanceProfile",
          "iam:UntagInstanceProfile"
        ]

        Resource = [
          "arn:aws:iam::252556588618:instance-profile/starttech-*"
        ]
      },
      {
        Sid    = "ManageGitHubOIDCProvider"
        Effect = "Allow"

        Action = [
          "iam:CreateOpenIDConnectProvider",
          "iam:DeleteOpenIDConnectProvider",
          "iam:GetOpenIDConnectProvider",
          "iam:UpdateOpenIDConnectProviderThumbprint",
          "iam:AddClientIDToOpenIDConnectProvider",
          "iam:RemoveClientIDFromOpenIDConnectProvider",
          "iam:TagOpenIDConnectProvider",
          "iam:UntagOpenIDConnectProvider"
        ]

        Resource = [
          "arn:aws:iam::252556588618:oidc-provider/token.actions.githubusercontent.com"
        ]
      },
      {
        Sid    = "ProtectTerraformExecutionRole"
        Effect = "Deny"

        Action = [
          "iam:DeleteRole",
          "iam:UpdateRole",
          "iam:UpdateAssumeRolePolicy",
          "iam:AttachRolePolicy",
          "iam:DetachRolePolicy",
          "iam:PutRolePolicy",
          "iam:DeleteRolePolicy",
          "iam:TagRole",
          "iam:UntagRole"
        ]

        Resource = "arn:aws:iam::252556588618:role/starttech-terraform-github-actions-role"
      },
      {
        Sid    = "ProtectTerraformManagedPolicies"
        Effect = "Deny"

        Action = [
          "iam:DeletePolicy",
          "iam:CreatePolicyVersion",
          "iam:DeletePolicyVersion",
          "iam:SetDefaultPolicyVersion",
          "iam:TagPolicy",
          "iam:UntagPolicy"
        ]

        Resource = "arn:aws:iam::252556588618:policy/starttech-terraform-*"
      },
      {
        Sid    = "ListIAMResources"
        Effect = "Allow"

        Action = [
          "iam:ListRoles",
          "iam:ListPolicies",
          "iam:ListInstanceProfiles",
          "iam:ListOpenIDConnectProviders",
          "iam:GetAccountSummary"
        ]

        Resource = "*"
      },

      {
        Sid      = "CreateEKSServiceLinkedRole"
        Effect   = "Allow"
        Action   = ["iam:CreateServiceLinkedRole"]
        Resource = "arn:aws:iam::252556588618:role/aws-service-role/eks.amazonaws.com/*"

        Condition = {
          StringEquals = {
            "iam:AWSServiceName" = "eks.amazonaws.com"
          }
        }
      }
    ]
  })

  tags = var.common_tags
}

resource "aws_iam_role_policy_attachment" "terraform_iam_management" {
  role       = aws_iam_role.terraform_github_actions.name
  policy_arn = aws_iam_policy.terraform_iam_management.arn
}


resource "aws_iam_policy" "terraform_eks" {
  name        = "${var.common_tags["Project"]}-terraform-eks-policy"
  description = "Allow Terraform GitHub Actions to manage EKS resources"

  policy = file("${path.module}/terraform-eks-policy.json")

  tags = var.common_tags
}

resource "aws_iam_role_policy_attachment" "terraform_eks" {
  role       = aws_iam_role.terraform_github_actions.name
  policy_arn = aws_iam_policy.terraform_eks.arn
}

resource "aws_iam_policy" "terraform_networking" {
  name        = "${var.common_tags["Project"]}-terraform-networking-policy"
  description = "Allow Terraform GitHub Actions to manage StartTech networking resources"

  policy = file("${path.module}/terraform-networking-policy.json")

  tags = var.common_tags
}

resource "aws_iam_role_policy_attachment" "terraform_networking" {
  role       = aws_iam_role.terraform_github_actions.name
  policy_arn = aws_iam_policy.terraform_networking.arn
}

resource "aws_iam_policy" "terraform_compute" {
  name        = "${var.common_tags["Project"]}-terraform-compute-policy"
  description = "Allow Terraform GitHub Actions to manage StartTech compute resources"

  policy = file("${path.module}/terraform-compute-policy.json")

  tags = var.common_tags
}

resource "aws_iam_role_policy_attachment" "terraform_compute" {
  role       = aws_iam_role.terraform_github_actions.name
  policy_arn = aws_iam_policy.terraform_compute.arn
}


resource "aws_iam_policy" "terraform_elasticache" {
  name        = "${var.common_tags["Project"]}-terraform-elasticache-policy"
  description = "Allow Terraform GitHub Actions to manage StartTech ElastiCache resources"

  policy = file("${path.module}/terraform-elasticache-policy.json")

  tags = var.common_tags
}

resource "aws_iam_role_policy_attachment" "terraform_elasticache" {
  role       = aws_iam_role.terraform_github_actions.name
  policy_arn = aws_iam_policy.terraform_elasticache.arn
}

resource "aws_iam_policy" "terraform_storage" {
  name        = "${var.common_tags["Project"]}-terraform-storage-policy"
  description = "Allow Terraform GitHub Actions to manage StartTech S3 and ECR resources"

  policy = file("${path.module}/terraform-storage-policy.json")

  tags = var.common_tags
}

resource "aws_iam_role_policy_attachment" "terraform_storage" {
  role       = aws_iam_role.terraform_github_actions.name
  policy_arn = aws_iam_policy.terraform_storage.arn
}

resource "aws_iam_policy" "terraform_cloudfront" {
  name        = "${var.common_tags["Project"]}-terraform-cloudfront-policy"
  description = "Allow Terraform GitHub Actions to manage StartTech CloudFront resources"

  policy = file("${path.module}/terraform-cloudfront-policy.json")

  tags = var.common_tags
}

resource "aws_iam_role_policy_attachment" "terraform_cloudfront" {
  role       = aws_iam_role.terraform_github_actions.name
  policy_arn = aws_iam_policy.terraform_cloudfront.arn
}