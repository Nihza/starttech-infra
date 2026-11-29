
# --------------------------------------------------
# CLOUDFRONT ORIGIN ACCESS CONTROL
# --------------------------------------------------

resource "aws_cloudfront_origin_access_control" "frontend" {
  name                              = "${var.common_tags["Project"]}-frontend-oac"
  description                       = "Origin access control for StartTech frontend S3 bucket"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}


# --------------------------------------------------
# CLOUDFRONT DISTRIBUTION
# --------------------------------------------------

resource "aws_cloudfront_distribution" "main" {
  enabled         = true
  is_ipv6_enabled = true
  comment         = "StartTech frontend and backend distribution"

  # S3 FRONTEND ORIGIN
  origin {
    domain_name              = var.frontend_bucket_domain_name
    origin_id                = "S3-Frontend"
    origin_access_control_id = aws_cloudfront_origin_access_control.frontend.id
  }




  # ALB BACKEND ORIGIN
  dynamic "origin" {
    for_each = var.alb_domain_name == null ? [] : [var.alb_domain_name]

    content {
      domain_name = origin.value
      origin_id   = "ALB-Backend"

      custom_origin_config {
        http_port              = 80
        https_port             = 443
        origin_protocol_policy = "http-only"
        origin_ssl_protocols   = ["TLSv1.2"]
      }
    }
  }


  # DEFAULT CACHE BEHAVIOR - FRONTEND
  default_cache_behavior {
    target_origin_id       = "S3-Frontend"
    viewer_protocol_policy = "redirect-to-https"

    allowed_methods = [
      "GET",
      "HEAD",
      "OPTIONS"
    ]

    cached_methods = [
      "GET",
      "HEAD"
    ]

    compress = true

    forwarded_values {
      query_string = false

      cookies {
        forward = "none"
      }
    }
  }



  # API CACHE BEHAVIOR - BACKEND
  dynamic "ordered_cache_behavior" {
    for_each = var.alb_domain_name == null ? [] : [var.alb_domain_name]

    content {
      path_pattern           = "/api/*"
      target_origin_id       = "ALB-Backend"
      viewer_protocol_policy = "redirect-to-https"

      allowed_methods = [
        "DELETE",
        "GET",
        "HEAD",
        "OPTIONS",
        "PATCH",
        "POST",
        "PUT"
      ]

      cached_methods = [
        "GET",
        "HEAD"
      ]

      compress = true

      forwarded_values {
        query_string = true
        headers      = ["*"]

        cookies {
          forward = "all"
        }
      }

      min_ttl     = 0
      default_ttl = 0
      max_ttl     = 0
    }
  }

  # DEFAULT ROOT OBJECT
  default_root_object = "index.html"

  # SPA ROUTING ERROR HANDLING
  custom_error_response {
    error_code         = 403
    response_code      = 200
    response_page_path = "/index.html"
  }

  custom_error_response {
    error_code         = 404
    response_code      = 200
    response_page_path = "/index.html"
  }

  # GEOGRAPHIC RESTRICTIONS
  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  # VIEWER CERTIFICATE
  viewer_certificate {
    cloudfront_default_certificate = true
    minimum_protocol_version       = "TLSv1.2_2021"
  }

  # PRICE CLASS
  price_class = "PriceClass_100"

  # TAGS
  tags = merge(var.common_tags, {
    Name = "${var.common_tags["Project"]}-cloudfront"
  })
}
