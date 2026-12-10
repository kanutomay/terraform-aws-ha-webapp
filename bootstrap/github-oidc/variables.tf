# Terraform variables definition
variable "project" {
  description = "The project name for the ha-webapp"
  type        = string
  default     = "ha-webapp"
}

variable "region" {
  description = "The AWS region for the ha-webapp"
  type        = string
  nullable    = false
  default     = "us-east-1"
}

variable "github_repository" {
  description = "The ha-webapp GitHub repository in the format owner/repo"
  type        = string
  nullable    = false
}

variable "github_repo_sub_claim_prefix" {
  description = "The prefix for the GitHub repository sub claim in the OIDC token"
  type        = string
  nullable    = false
}

variable "github_environment" {
  description = "The GitHub environment for the ha-webapp"
  type        = string
  nullable    = false
}

variable "application_terraform_state_bucket" {
  description = "The ha-webapp S3 bucket name for storing the Terraform state"
  type        = string
}

variable "application_terraform_state_key" {
  description = "The ha-webapp key for the Terraform state file in the S3 bucket"
  type        = string
}
