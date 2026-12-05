# Outputs for the GitHub OIDC bootstrap
output "github_oidc_role_arn" {
  description = "The ARN of the GitHub Actions OIDC role"
  value       = aws_iam_role.pr_plan.arn
}
