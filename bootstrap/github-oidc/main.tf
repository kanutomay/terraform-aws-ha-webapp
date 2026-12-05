# Main Terraform configuration for the GitHub OIDC bootstrap

##  Create OIDC provider for GitHub Actions
### Note: For certain OIDC identity providers (e.g., Auth0, GitHub, GitLab, Google, or those using an Amazon S3-hosted JWKS endpoint), AWS relies on its own library of trusted root certificate authorities (CAs) for validation instead of using any configured thumbprints. In these cases, any configured thumbprint_list is retained in the configuration but not used for verification.
resource "aws_iam_openid_connect_provider" "github" {
  url             = "https://token.actions.githubusercontent.com"
  client_id_list  = ["sts.amazonaws.com"]
  thumbprint_list = ["ab9d0263244dd0326eb67015705a667e79cfe998"]
}

## Create IAM trust policy document for GitHub Actions OIDC assume role
data "aws_iam_policy_document" "github_oidc_assume_role" {
  statement {
    sid     = "GitHubActionsOIDC"
    actions = ["sts:AssumeRoleWithWebIdentity"]
    effect  = "Allow"
    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.github.arn]
    }
    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }
    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:sub"
      values   = ["${var.github_repo_sub_claim_prefix}:pull_request"]
    }
  }
}

## Create role for GitHub Actions OIDC provider
resource "aws_iam_role" "pr_plan" {
  description        = "Assumed by GitHub Actions PR workflows via OIDC for terraform plan"
  name               = "${var.project}-github-actions-pr-plan"
  assume_role_policy = data.aws_iam_policy_document.github_oidc_assume_role.json
}


## Attach AWS managed ReadOnlyAccess policy to the GitHub Actions OIDC role
resource "aws_iam_role_policy_attachment" "read_only" {
  role       = aws_iam_role.pr_plan.name
  policy_arn = "arn:aws:iam::aws:policy/ReadOnlyAccess"
}

## Create inline policy for minimal S3 Terraform state access for the plan stage:
### List the Terraform state bucket, read the Terraform state file, and manage the Terraform lock file
data "aws_iam_policy_document" "terraform_state_plan" {
  statement {
    sid    = "ListTerraformStateBucket"
    effect = "Allow"
    actions = [
      "s3:ListBucket"
    ]
    resources = [
      "arn:aws:s3:::${var.terraform_state_bucket}"
    ]
  }

  statement {
    sid    = "ReadOnlyTerraformState"
    effect = "Allow"
    actions = [
      "s3:GetObject"
    ]
    resources = [
      "arn:aws:s3:::${var.terraform_state_bucket}/${var.terraform_state_key}"
    ]
  }

  statement {
    sid    = "ReadWriteDeleteTerraformLockFile"
    effect = "Allow"
    actions = [
      "s3:GetObject",
      "s3:PutObject",
      "s3:DeleteObject"
    ]
    resources = [
      "arn:aws:s3:::${var.terraform_state_bucket}/${var.terraform_state_key}.tflock"
    ]
  }

}

## Attach the inline policy to the GitHub Actions OIDC role
resource "aws_iam_role_policy" "terraform_state_plan" {
  name   = "github-actions-terraform-state-plan-access"
  role   = aws_iam_role.pr_plan.id
  policy = data.aws_iam_policy_document.terraform_state_plan.json
}


