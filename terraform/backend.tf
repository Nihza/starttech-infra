terraform {
  backend "s3" {
    bucket       = "starttech-terraform-state-252556588618"
    key          = "starttech/dev/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}
