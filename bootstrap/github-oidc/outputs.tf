# Outputs for the GitHub OIDC bootstrap
output "github_oidc_role_arn" {
  description = "The ARN of the GitHub Actions OIDC role"
  value       = aws_iam_role.pr_plan.arn
}

output "application_terraform_state_bucket" {
  description = "The name of the application Terraform state bucket"
  value       = var.application_terraform_state_bucket
}

output "application_terraform_state_key" {
  description = "The key for the application Terraform state file in the S3 bucket"
  value       = var.application_terraform_state_key
}

output "aws_account_id" {
  description = "The AWS account ID for the ha-webapp"
  value       = data.aws_caller_identity.current.account_id
}

output "aws_region" {
  description = "The AWS region for the ha-webapp"
  value       = data.aws_region.current.region
}

output "github_repository" {
  description = "The ha-webapp GitHub repository in the format owner/repo"
  value       = var.github_repository
}

output "github_repo_sub_claim_prefix" {
  description = "The prefix for the GitHub repository sub claim in the OIDC token"
  value       = var.github_repo_sub_claim_prefix
}

output "github_environment" {
  description = "The GitHub environment for the ha-webapp"
  value       = var.github_environment
}
