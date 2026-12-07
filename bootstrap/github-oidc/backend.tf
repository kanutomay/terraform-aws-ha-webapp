terraform {
  # Configure the S3 backend for storing Terraform state
  backend "s3" {
    key          = "bootstrap/github-oidc/terraform.tfstate"
    encrypt      = true
    use_lockfile = true
  }
}
