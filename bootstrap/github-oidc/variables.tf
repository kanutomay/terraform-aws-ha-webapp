# Terraform variables definition
variable "project" {
  description = "The project name"
  type        = string
  default     = "ha-webapp"
}

variable "region" {
  description = "The AWS region"
  type        = string
  default     = "us-east-1"
}

variable "github_repository" {
  description = "The GitHub repository in the format owner/repo"
  type        = string
  default     = "kanutomay/terraform-aws-ha-webapp"
}

variable "terraform_state_bucket" {
  description = "The S3 bucket name for storing Terraform state"
  type        = string
}

variable "terraform_state_key" {
  description = "The key for the Terraform state file in the S3 bucket"
  type        = string
}
