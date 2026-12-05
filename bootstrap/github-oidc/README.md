# GitHub OIDC Bootstrap

This configuration establishes **secure OpenID Connect (OIDC) authentication** between GitHub Actions and AWS, eliminating the need for long-lived AWS credentials in your repository.

## What It Creates

- **AWS IAM OpenID Connect Provider**: Trusts GitHub Actions as a federated identity provider
- **IAM Role**: `{project}-github-actions-pr-plan` for GitHub Actions PR workflows to assume via OIDC
- **Trust Policy**: Scoped to your repository with `pull_request` event restriction
- **Permissions**: 
  - **ReadOnlyAccess**: AWS managed policy for read-only access to resources
  - **Terraform State Policy**: Minimal inline policy for S3 state access during plan stage

## Permissions Trade-off: ReadOnlyAccess

The `ReadOnlyAccess` AWS managed policy provides broad read permissions across all AWS services. This is a reasonable trade-off for CI/CD validation workflows:

**Benefits:**
- Covers resources you haven't anticipated
- Works with auto-discovery and monitoring tools
- Easier than maintaining custom read-only policies

**Security Note:** The role is restricted to `pull_request` events only and includes minimal S3 write permissions for lock file management. No write permissions to AWS resources are granted.

## Prerequisites

- AWS account with administrator credentials
- Terraform >= 1.11
- S3 bucket for Terraform state

## Deployment

Apply this configuration **manually with AWS administrator credentials**. This is a one-time bootstrap step and cannot be automated without credentials.

```sh
cd bootstrap/github-oidc/

# Initialize Terraform with your state backend configuration
terraform init \
  -backend-config="bucket=<your-state-bucket>" \
  -backend-config="key=<your-state-key>" \
  -backend-config="region=<your-aws-region>"

# Validate formatting and configuration
terraform fmt -check -recursive ../..
terraform validate

# Review changes
terraform plan

# Apply the configuration
terraform apply
```

## Post-Deployment: GitHub Secrets and Variables

After successfully applying this bootstrap configuration, configure GitHub secrets and variables for your repository:

```sh
# From the repository root
./scripts/setup_gh_vars_secrets.sh
```

This script sets up all required GitHub Actions secrets and variables needed for your CI/CD workflows to function properly.

## Documentation

After infrastructure changes, regenerate the README documentation references:

```sh
# From the repository root
./scripts/gen-docs.sh
```

This updates the auto-generated Terraform documentation tables in all README files.


## Configuration

Set the required variables in `terraform.tfvars`:

```hcl
terraform_state_bucket = "your-terraform-state-bucket"
terraform_state_key    = "your/key/terraform.tfstate"
github_repository      = "your-org/your-repo"
project                = "your-project-name"
```

## Usage in GitHub Actions

Once applied, reference the role ARN in your GitHub Actions workflows:

```yaml
jobs:
  plan:
    runs-on: ubuntu-latest
    permissions:
      id-token: write
      contents: read
      pull-requests: write
    steps:
      - uses: aws-actions/configure-aws-credentials@v4
        with:
          role-to-assume: arn:aws:iam::YOUR-ACCOUNT-ID:role/ha-webapp-github-actions-pr-plan
          aws-region: us-east-1
      - run: terraform plan
```

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
|------|---------|
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.11 |
| <a name="requirement_aws"></a> [aws](#requirement\_aws) | ~> 6.0 |

## Modules

No modules.

## Resources

| Name | Type |
|------|------|
| [aws_iam_openid_connect_provider.github](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_openid_connect_provider) | resource |
| [aws_iam_role.pr_plan](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role) | resource |
| [aws_iam_role_policy.terraform_state_plan](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy) | resource |
| [aws_iam_role_policy_attachment.read_only](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy_attachment) | resource |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_github_repo_sub_claim_prefix"></a> [github\_repo\_sub\_claim\_prefix](#input\_github\_repo\_sub\_claim\_prefix) | The prefix for the GitHub repository sub claim in the OIDC token | `string` | `"repo:kanutomay@66135891/terraform-aws-ha-webapp@1472644580"` | no |
| <a name="input_github_repository"></a> [github\_repository](#input\_github\_repository) | The ha-webapp GitHub repository in the format owner/repo | `string` | `"kanutomay/terraform-aws-ha-webapp"` | no |
| <a name="input_project"></a> [project](#input\_project) | The project name for the ha-webapp | `string` | `"ha-webapp"` | no |
| <a name="input_region"></a> [region](#input\_region) | The AWS region for the ha-webapp | `string` | `"us-east-1"` | no |
| <a name="input_terraform_state_bucket"></a> [terraform\_state\_bucket](#input\_terraform\_state\_bucket) | The ha-webapp S3 bucket name for storing the Terraform state | `string` | n/a | yes |
| <a name="input_terraform_state_key"></a> [terraform\_state\_key](#input\_terraform\_state\_key) | The ha-webapp key for the Terraform state file in the S3 bucket | `string` | n/a | yes |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_aws_region"></a> [aws\_region](#output\_aws\_region) | The AWS region for the ha-webapp |
| <a name="output_github_oidc_role_arn"></a> [github\_oidc\_role\_arn](#output\_github\_oidc\_role\_arn) | The ARN of the GitHub Actions OIDC role |
| <a name="output_github_repo_sub_claim_prefix"></a> [github\_repo\_sub\_claim\_prefix](#output\_github\_repo\_sub\_claim\_prefix) | The prefix for the GitHub repository sub claim in the OIDC token |
| <a name="output_github_repository"></a> [github\_repository](#output\_github\_repository) | The ha-webapp GitHub repository in the format owner/repo |
| <a name="output_terraform_state_bucket"></a> [terraform\_state\_bucket](#output\_terraform\_state\_bucket) | The name of the Terraform state bucket |
| <a name="output_terraform_state_key"></a> [terraform\_state\_key](#output\_terraform\_state\_key) | The key for the Terraform state file in the S3 bucket |
<!-- END_TF_DOCS -->

