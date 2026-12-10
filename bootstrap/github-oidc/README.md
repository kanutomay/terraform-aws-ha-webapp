# GitHub OIDC Bootstrap

This configuration establishes **secure OpenID Connect (OIDC) authentication** between GitHub Actions and AWS, eliminating the need for long-lived AWS credentials in your repository.

## What It Creates

- A GitHub Actions IAM OIDC provider.
- A PR-plan role with a trust policy scoped to the configured repository
  subject, audience, and pull-request context.
- Four custom read policies for the network, ALB, compute, and observability
  modules.
- An inline policy to read the application state and manage its S3 lock file.

## Permissions Trade-off

The custom policies replace the broad AWS-managed `ReadOnlyAccess` policy.
They grant the reads needed by the current application resources, although some
AWS APIs require wildcard resource scopes or broader read actions.

This reduces access compared with account-wide `ReadOnlyAccess`, but the policies
must be maintained as resources or provider behavior change. Test changes
against deployed state and investigate any access denials before adding
permissions.

The role does not apply application changes. Its S3 write permissions are
limited to the application state lock file; state itself can contain sensitive
information.

## Prerequisites

- AWS account with administrator credentials
- Terraform >= 1.11
- S3 bucket for Terraform state

## Configuration

Copy [`terraform.tfvars.example`](terraform.tfvars.example) to `terraform.tfvars`
and replace the placeholders with your values.

The subject prefix in the example file is an example of the immutable format; use the value
for your repository as described below. `github_repository` alone does not set
the role's subject condition.

## Deployment

Apply this configuration **manually with AWS administrator credentials**. This is a one-time bootstrap step and cannot be automated without credentials.

```sh
cd bootstrap/github-oidc/

# Initialize Terraform with your state backend configuration
terraform init \
  -backend-config="bucket=<your-state-bucket>" \
  -backend-config="region=<your-aws-region>"

# Validate formatting and configuration
terraform fmt -check -recursive ../..
terraform validate

# Review changes
terraform plan

# Apply the configuration
terraform apply
```

The bootstrap's state key is fixed in `backend.tf`
(`bootstrap/github-oidc/terraform.tfstate`), so `init` only needs the bucket and region.

## Post-Deployment: GitHub Secrets and Variables

After successfully applying this bootstrap configuration, copy
[`secrets.env.example`](secrets.env.example) to `secrets.env` and replace the
placeholder emails with addresses you control. The recipient map must be a
single-line JSON object of logical names to email addresses, optionally wrapped
in single quotes. The script reads the file without executing it. The local
`secrets.env` file is ignored by Git and must not be committed. Ensure `jq`
and an authenticated GitHub CLI are available, then configure the repository:

```sh
# From the repository root
./scripts/setup_gh_vars_secrets.sh
```

The script sets up the GitHub Actions secrets and variables. Rerun it after
changing the recipient map or if a previous run stored the wrong secret value.

## Documentation

After infrastructure changes, regenerate the README documentation references:

```sh
# From the repository root
./scripts/gen-docs.sh
```

This updates the auto-generated Terraform documentation tables in all README files.


## GitHub OIDC Subject and Immutable IDs

The IAM role's trust policy requires an exact match for both the audience
`sts.amazonaws.com` and the OIDC subject (`sub`). For a `pull_request` job
without a GitHub environment, this configuration constructs the subject as
`github_repo_sub_claim_prefix` followed by `:pull_request`.

GitHub's immutable subject format includes the numeric owner and repository
IDs in the prefix:

```text
repo:OWNER@OWNER-ID/REPO@REPO-ID:pull_request
```

The IDs prevent a different repository from matching the same subject if a
name is reused. GitHub uses this format for repositories created after July 15,
2026, and for older repositories that opted in; renames or transfers after that
date also move repositories to the immutable format. Older repositories may
still use the legacy `repo:OWNER/REPO:pull_request` format. Because the subject
also contains names, a rename or transfer can require a trust policy update
even when IDs are included. See
[GitHub's immutable subject documentation](https://docs.github.com/en/actions/reference/security/oidc#immutable-subject-claims).

To check your repository's OIDC settings, authenticate with `gh` and run:

```sh
gh api repos/OWNER/REPO/actions/oidc/customization/sub
```

For the default subject template, use the returned `sub_claim_prefix` as
`github_repo_sub_claim_prefix`, without adding `:pull_request`; Terraform adds
that suffix. `use_default: true` does not mean that immutable IDs are disabled:
check `use_immutable_subject` and the returned prefix. If the prefix is not
returned, check your repository's settings and the actual subject used by the
workflow rather than guessing. A customized subject template or a job using a
GitHub environment can change the full subject format; this configuration's
fixed `:pull_request` suffix would then need to be updated to match.

If AWS rejects `AssumeRoleWithWebIdentity` with `AccessDenied`, check the
workflow logs and the corresponding CloudTrail event in the AWS region used by
the workflow. In the reported case, CloudTrail's `userIdentity.principalId`
contained the actual subject with IDs, while the trust policy lacked them.
Compare the subject, audience and role trust policy; a mismatch is one
possible cause, not the only cause of an access denial. Update the Terraform
variable, review and apply the bootstrap configuration with administrator
credentials, then rerun the workflow. Do not print or share the raw OIDC token.

## Usage in GitHub Actions

See [terraform-plan.yml](../../.github/workflows/terraform-plan.yml). The plan job
assumes the role and produces a counts-only summary; a separate job posts the
PR comment. Fork PRs do not run the AWS-backed plan.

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
| [aws_iam_policy.tfplan_alb_module](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_policy) | resource |
| [aws_iam_policy.tfplan_compute_module](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_policy) | resource |
| [aws_iam_policy.tfplan_network_module](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_policy) | resource |
| [aws_iam_policy.tfplan_observability_module](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_policy) | resource |
| [aws_iam_role.pr_plan](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role) | resource |
| [aws_iam_role_policy.terraform_state_plan](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy) | resource |
| [aws_iam_role_policy_attachment.tfplan_alb_module](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy_attachment) | resource |
| [aws_iam_role_policy_attachment.tfplan_compute_module](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy_attachment) | resource |
| [aws_iam_role_policy_attachment.tfplan_network_module](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy_attachment) | resource |
| [aws_iam_role_policy_attachment.tfplan_observability_module](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy_attachment) | resource |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_application_terraform_state_bucket"></a> [application\_terraform\_state\_bucket](#input\_application\_terraform\_state\_bucket) | The ha-webapp S3 bucket name for storing the Terraform state | `string` | n/a | yes |
| <a name="input_application_terraform_state_key"></a> [application\_terraform\_state\_key](#input\_application\_terraform\_state\_key) | The ha-webapp key for the Terraform state file in the S3 bucket | `string` | n/a | yes |
| <a name="input_github_environment"></a> [github\_environment](#input\_github\_environment) | The GitHub environment for the ha-webapp | `string` | n/a | yes |
| <a name="input_github_repo_sub_claim_prefix"></a> [github\_repo\_sub\_claim\_prefix](#input\_github\_repo\_sub\_claim\_prefix) | The prefix for the GitHub repository sub claim in the OIDC token | `string` | n/a | yes |
| <a name="input_github_repository"></a> [github\_repository](#input\_github\_repository) | The ha-webapp GitHub repository in the format owner/repo | `string` | n/a | yes |
| <a name="input_project"></a> [project](#input\_project) | The project name for the ha-webapp | `string` | `"ha-webapp"` | no |
| <a name="input_region"></a> [region](#input\_region) | The AWS region for the ha-webapp | `string` | `"us-east-1"` | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_application_terraform_state_bucket"></a> [application\_terraform\_state\_bucket](#output\_application\_terraform\_state\_bucket) | The name of the application Terraform state bucket |
| <a name="output_application_terraform_state_key"></a> [application\_terraform\_state\_key](#output\_application\_terraform\_state\_key) | The key for the application Terraform state file in the S3 bucket |
| <a name="output_aws_account_id"></a> [aws\_account\_id](#output\_aws\_account\_id) | The AWS account ID for the ha-webapp |
| <a name="output_aws_region"></a> [aws\_region](#output\_aws\_region) | The AWS region for the ha-webapp |
| <a name="output_github_environment"></a> [github\_environment](#output\_github\_environment) | The GitHub environment for the ha-webapp |
| <a name="output_github_oidc_role_arn"></a> [github\_oidc\_role\_arn](#output\_github\_oidc\_role\_arn) | The ARN of the GitHub Actions OIDC role |
| <a name="output_github_repo_sub_claim_prefix"></a> [github\_repo\_sub\_claim\_prefix](#output\_github\_repo\_sub\_claim\_prefix) | The prefix for the GitHub repository sub claim in the OIDC token |
| <a name="output_github_repository"></a> [github\_repository](#output\_github\_repository) | The ha-webapp GitHub repository in the format owner/repo |
<!-- END_TF_DOCS -->

