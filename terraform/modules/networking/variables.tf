
variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
}


variable "public_subnets" {
  description = "CIDR blocks for public subnets"
  type        = list(string)

  validation {
    condition     = length(var.public_subnets) == 2
    error_message = "Exactly two public subnets are required."
  }
}

variable "private_subnets" {
  description = "CIDR blocks for private subnets"
  type        = list(string)

  validation {
    condition     = length(var.private_subnets) == 2
    error_message = "Exactly two private subnets are required."
  }
}

variable "common_tags" {
  description = "Common tags applied to networking resources"
  type        = map(string)
}

