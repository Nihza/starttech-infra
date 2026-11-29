
# -----------------------------------------
# VPC CNI ADD-ON
# -----------------------------------------

resource "aws_eks_addon" "vpc_cni" {
  cluster_name = aws_eks_cluster.main.name
  addon_name   = "vpc-cni"

  resolve_conflicts_on_create = "OVERWRITE"
  resolve_conflicts_on_update = "PRESERVE"

  tags = var.common_tags

  depends_on = [
    aws_eks_node_group.main,
    aws_iam_role_policy_attachment.eks_cni_policy
  ]
}


# -----------------------------------------
# KUBE-PROXY ADD-ON
# -----------------------------------------

resource "aws_eks_addon" "kube_proxy" {
  cluster_name = aws_eks_cluster.main.name
  addon_name   = "kube-proxy"

  resolve_conflicts_on_create = "OVERWRITE"
  resolve_conflicts_on_update = "PRESERVE"

  tags = var.common_tags

  depends_on = [
    aws_eks_node_group.main
  ]
}


# -----------------------------------------
# COREDNS ADD-ON
# -----------------------------------------

resource "aws_eks_addon" "coredns" {
  cluster_name = aws_eks_cluster.main.name
  addon_name   = "coredns"

  resolve_conflicts_on_create = "OVERWRITE"
  resolve_conflicts_on_update = "PRESERVE"

  tags = var.common_tags

  depends_on = [
    aws_eks_node_group.main
  ]
}


# -----------------------------------------
# EKS POD IDENTITY AGENT ADD-ON
# -----------------------------------------

resource "aws_eks_addon" "pod_identity_agent" {
  cluster_name = aws_eks_cluster.main.name
  addon_name   = "eks-pod-identity-agent"

  resolve_conflicts_on_create = "OVERWRITE"
  resolve_conflicts_on_update = "PRESERVE"

  tags = var.common_tags

  depends_on = [
    aws_eks_node_group.main
  ]
}