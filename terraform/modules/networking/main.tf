

data "aws_availability_zones" "available" {
  state = "available"
}

locals {
  availability_zones = slice(
    data.aws_availability_zones.available.names,
    0,
    2
  )
}



# --------------------------------------------------
# VPC
# --------------------------------------------------

resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = merge(var.common_tags, {
    Name = "${var.common_tags["Project"]}-vpc"
  })
}



# --------------------------------------------------
# PUBLIC SUBNETS
# --------------------------------------------------

resource "aws_subnet" "public" {
  count = length(var.public_subnets)

  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.public_subnets[count.index]
  availability_zone       = local.availability_zones[count.index]
  map_public_ip_on_launch = true

  tags = merge(var.common_tags, {
    Name = "${var.common_tags["Project"]}-public-${count.index + 1}"
    Type = "Public"

    "kubernetes.io/role/elb" = "1"
  })
}

# --------------------------------------------------
# PRIVATE SUBNETS
# --------------------------------------------------

resource "aws_subnet" "private" {
  count = length(var.private_subnets)

  vpc_id            = aws_vpc.main.id
  cidr_block        = var.private_subnets[count.index]
  availability_zone = local.availability_zones[count.index]

  tags = merge(var.common_tags, {
    Name = "${var.common_tags["Project"]}-private-${count.index + 1}"
    Type = "Private"

    "kubernetes.io/role/internal-elb" = "1"
  })
}


# --------------------------------------------------
# INTERNET GATEWAY
# --------------------------------------------------

resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id

  tags = merge(var.common_tags, {
    Name = "${var.common_tags["Project"]}-igw"
  })
}

# --------------------------------------------------
# NAT GATEWAY
# --------------------------------------------------

resource "aws_eip" "nat" {
  domain = "vpc"

  tags = merge(var.common_tags, {
    Name = "${var.common_tags["Project"]}-nat-eip"
  })

  depends_on = [aws_internet_gateway.main]
}

resource "aws_nat_gateway" "main" {
  allocation_id = aws_eip.nat.id
  subnet_id     = aws_subnet.public[0].id

  tags = merge(var.common_tags, {
    Name = "${var.common_tags["Project"]}-nat-gateway"
  })
  depends_on = [aws_internet_gateway.main]

}

# --------------------------------------------------
# PUBLIC ROUTE TABLE
# --------------------------------------------------

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.main.id
  }

  tags = merge(var.common_tags, {
    Name = "${var.common_tags["Project"]}-public-rt"
  })
}

resource "aws_route_table_association" "public" {
  count = length(aws_subnet.public)

  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}


# --------------------------------------------------
# PRIVATE ROUTE TABLE
# --------------------------------------------------

resource "aws_route_table" "private" {
  count = length(aws_subnet.private)

  vpc_id = aws_vpc.main.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.main.id
  }

  tags = merge(var.common_tags, {
    Name = "${var.common_tags["Project"]}-private-rt-${count.index + 1}"
  })
}

resource "aws_route_table_association" "private" {
  count = length(aws_subnet.private)

  subnet_id      = aws_subnet.private[count.index].id
  route_table_id = aws_route_table.private[count.index].id
}

# --------------------------------------------------
# SECURITY GROUPS
# --------------------------------------------------

# ALB Security group

resource "aws_security_group" "alb" {
  name        = "${var.common_tags["Project"]}-alb-sg"
  description = "Security group for Application Load Balancer"
  vpc_id      = aws_vpc.main.id

  tags = merge(var.common_tags, {
    Name = "${var.common_tags["Project"]}-alb-sg"
  })
}

# eks_nodes Security group

resource "aws_security_group" "eks_nodes" {
  name        = "${var.common_tags["Project"]}-eks-nodes-sg"
  description = "Security group for EKS worker nodes"
  vpc_id      = aws_vpc.main.id

  tags = merge(var.common_tags, {
    Name = "${var.common_tags["Project"]}-eks-nodes-sg"
  })
}

# Alb ingress rules

resource "aws_vpc_security_group_ingress_rule" "alb_http" {
  security_group_id = aws_security_group.alb.id

  description = "Allow HTTP traffic"
  ip_protocol = "tcp"
  from_port   = 80
  to_port     = 80
  cidr_ipv4   = "0.0.0.0/0"
}

resource "aws_vpc_security_group_ingress_rule" "alb_https" {
  security_group_id = aws_security_group.alb.id

  description = "Allow HTTPS traffic"
  ip_protocol = "tcp"
  from_port   = 443
  to_port     = 443
  cidr_ipv4   = "0.0.0.0/0"
}

# alb egress rules
resource "aws_vpc_security_group_egress_rule" "alb_outbound" {
  security_group_id = aws_security_group.alb.id

  description = "Allow outbound traffic"
  ip_protocol = "-1"
  cidr_ipv4   = "0.0.0.0/0"
}


# eks_nodes ingress rules

resource "aws_vpc_security_group_ingress_rule" "eks_from_alb" {
  security_group_id            = aws_security_group.eks_nodes.id
  referenced_security_group_id = aws_security_group.alb.id

  description = "Allow application traffic from ALB"
  ip_protocol = "tcp"
  from_port   = 8080
  to_port     = 8080
}


resource "aws_vpc_security_group_ingress_rule" "eks_node_internal" {
  security_group_id            = aws_security_group.eks_nodes.id
  referenced_security_group_id = aws_security_group.eks_nodes.id

  description = "Allow communication between worker nodes"
  ip_protocol = "-1"
}


# eks_nodes egress rules

resource "aws_vpc_security_group_egress_rule" "eks_nodes_outbound" {
  security_group_id = aws_security_group.eks_nodes.id

  description = "Allow outbound traffic"
  ip_protocol = "-1"
  cidr_ipv4   = "0.0.0.0/0"
}

