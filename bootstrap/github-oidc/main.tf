# Main Terraform configuration for the GitHub OIDC bootstrap

##  Create OIDC provider for GitHub Actions
### Note: For certain OIDC identity providers (e.g., Auth0, GitHub, GitLab, Google, or those using an Amazon S3-hosted JWKS endpoint), AWS relies on its own library of trusted root certificate authorities (CAs) for validation instead of using any configured thumbprints. In these cases, any configured thumbprint_list is retained in the configuration but not used for verification.
resource "aws_iam_openid_connect_provider" "github" {
  url             = "https://token.actions.githubusercontent.com"
  client_id_list  = ["sts.amazonaws.com"]
  thumbprint_list = ["ab9d0263244dd0326eb67015705a667e79cfe998"]
}

## Create role for GitHub Actions OIDC provider
resource "aws_iam_role" "pr_plan" {
  description        = "Assumed by GitHub Actions PR workflows via OIDC for terraform plan"
  name               = "${var.project}-github-actions-pr-plan"
  assume_role_policy = data.aws_iam_policy_document.github_oidc_assume_role.json
}

## create network module IAM policy for terraform plan
resource "aws_iam_policy" "tfplan_network_module" {
  name        = "${var.project}-github-actions-tfplan-network-module"
  description = "IAM policy for GitHub Actions to perform terraform plan on the network module"
  path        = "/"
  policy      = data.aws_iam_policy_document.tfplan_network_module.json
}

## create alb module IAM policy for terraform plan
resource "aws_iam_policy" "tfplan_alb_module" {
  name        = "${var.project}-github-actions-tfplan-alb-module"
  description = "IAM policy for GitHub Actions to perform terraform plan on the alb module"
  path        = "/"
  policy      = data.aws_iam_policy_document.tfplan_alb_module.json
}

## create compute module IAM policy for terraform plan
resource "aws_iam_policy" "tfplan_compute_module" {
  name        = "${var.project}-github-actions-tfplan-compute-module"
  description = "IAM policy for GitHub Actions to perform terraform plan on the compute module"
  path        = "/"
  policy      = data.aws_iam_policy_document.tfplan_compute_module.json
}

## create observability module IAM policy for terraform plan
resource "aws_iam_policy" "tfplan_observability_module" {
  name        = "${var.project}-github-actions-tfplan-observability-module"
  description = "IAM policy for GitHub Actions to perform terraform plan on the observability module"
  path        = "/"
  policy      = data.aws_iam_policy_document.tfplan_observability_module.json
}

## Attach the inline policy for minimal Application Terraform state S3 access to the GitHub Actions OIDC role
resource "aws_iam_role_policy" "terraform_state_plan" {
  name   = "${var.project}-github-actions-terraform-state-plan-access"
  role   = aws_iam_role.pr_plan.id
  policy = data.aws_iam_policy_document.terraform_state_plan.json
}

## Attach custom managed network module policy to the GitHub Actions OIDC role
resource "aws_iam_role_policy_attachment" "tfplan_network_module" {
  role       = aws_iam_role.pr_plan.name
  policy_arn = aws_iam_policy.tfplan_network_module.arn
}

## Attach custom managed alb module policy to the GitHub Actions OIDC role
resource "aws_iam_role_policy_attachment" "tfplan_alb_module" {
  role       = aws_iam_role.pr_plan.name
  policy_arn = aws_iam_policy.tfplan_alb_module.arn
}

## Attach custom managed compute module policy to the GitHub Actions OIDC role
resource "aws_iam_role_policy_attachment" "tfplan_compute_module" {
  role       = aws_iam_role.pr_plan.name
  policy_arn = aws_iam_policy.tfplan_compute_module.arn
}

## Attach custom managed observability module policy to the GitHub Actions OIDC role
resource "aws_iam_role_policy_attachment" "tfplan_observability_module" {
  role       = aws_iam_role.pr_plan.name
  policy_arn = aws_iam_policy.tfplan_observability_module.arn
}
