
variable "common_tags" {
  description = "Common tags applied to CDN resources"
  type        = map(string)
}

variable "frontend_bucket_domain_name" {
  description = "Regional domain name of the S3 frontend bucket"
  type        = string
}

variable "alb_domain_name" {
  description = "DNS name of the Application Load Balancer"
  type        = string
}
