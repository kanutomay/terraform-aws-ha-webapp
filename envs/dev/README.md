# Dev Root Module

## Overview

Connects the network, ALB, compute, and observability modules for one
deployment. The S3 backend is managed separately from these resources.

## Configuration and deployment

1. Use Terraform >= 1.11 and an AWS profile with permissions for the resources,
   state bucket, and SSM access. Use an AWS region that supports the regional
   NAT gateway configuration.
2. Create an S3 state bucket separately, enable versioning and block public
   access. Configure access to the state object and S3 lock file. The Terraform
   backend enables encryption and S3-native locking; it does not create or
   configure the bucket.
3. Use `dev.tfvars` for deployment values.
   Adjust the project, region, AZs, CIDR, instance type, and ASG sizes. Supply
   two to four distinct available AZs in the selected region. Set `enable_waf`
   explicitly or leave it `null` to enable WAF outside `dev`.
4. Copy `environment.tfvars.example` to create another environment's file;
   `dev.tfvars` holds the committed dev values used by CI.
5. Set `TF_VAR_notification_recipients` to a map of logical names to email
   addresses you control. Do not set `notification_recipients` in `dev.tfvars`
   if using the environment variable: `-var-file` values take
   precedence. Confirm the SNS subscription emails. Addresses remain in
   Terraform state and may appear in plan output; protect both.
6. Initialize with your own backend values, check formatting and validate the
   configuration, then review and apply the plan:

   ```sh
   export AWS_PROFILE="<your-aws-profile>"
   export TF_VAR_notification_recipients='{"operations":"<your-email-address>"}'
   terraform init \
     -backend-config="bucket=<your-state-bucket>" \
     -backend-config="key=<your-state-key>" \
     -backend-config="region=<your-state-bucket-region>"
   terraform fmt -check -recursive ../..
   terraform validate
   terraform plan -var-file=dev.tfvars
   terraform apply -var-file=dev.tfvars
   ```

   Replace the placeholder with a real email address; addresses containing
   `@example` are rejected by validation. The backend uses partial
   configuration, so supply all three values above. If
   changing an already initialized backend, follow Terraform's reinitialization
   instructions and handle existing state carefully.

7. Review `terraform output` and open the ALB DNS name. When finished, run
   `terraform destroy -var-file=dev.tfvars`. Dev log buckets use `force_destroy`,
   which deletes their contents. Outside dev, nonempty log buckets may prevent
   destruction until handled separately. The state bucket is not destroyed by
   this configuration.

`dev.tfvars` is committed and used by CI, so keep it free of sensitive values:
supply `notification_recipients` through `TF_VAR_notification_recipients`
instead. Never commit real email addresses, credentials, plans or state.
Terraform does not load `dev.tfvars` automatically; pass it with `-var-file`.
`environment.tfvars.example` contains only placeholders.

## Updating generated references

Regenerate the sections between the terraform-docs markers without replacing
the handwritten text. The script runs terraform-docs v0.20.0 in a container
(Podman), the same version CI uses, with the settings in
`.terraform-docs-leaf.yml` (modules) and `.terraform-docs-root.yml` (this root
module):

```sh
# From the repository root
./scripts/gen-docs.sh
```

## Upgrading from `emails_list`

Subscriptions are now keyed by logical name instead of email address, so an
existing deployment plans a delete and create for each one, and every recipient
must confirm again. To keep confirmed subscriptions, move them in state locally
before planning (state changes are not committed):

```sh
terraform state mv \
  'module.observability.aws_sns_topic_subscription.this["<old-email>"]' \
  'module.observability.aws_sns_topic_subscription.this["<logical-name>"]'
```

Repeat for `aws_sns_topic_subscription.route53` when deploying outside
`us-east-1`. Do not use `moved` blocks: they would commit email addresses.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
|------|---------|
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.11 |
| <a name="requirement_aws"></a> [aws](#requirement\_aws) | ~> 6.0 |

## Modules

| Name | Source | Version |
|------|--------|---------|
| <a name="module_alb"></a> [alb](#module\_alb) | ../../modules/alb | n/a |
| <a name="module_compute"></a> [compute](#module\_compute) | ../../modules/compute | n/a |
| <a name="module_network"></a> [network](#module\_network) | ../../modules/network | n/a |
| <a name="module_observability"></a> [observability](#module\_observability) | ../../modules/observability | n/a |

## Resources

No resources.

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_asg_max_size"></a> [asg\_max\_size](#input\_asg\_max\_size) | The maximum size of the auto scaling group | `number` | n/a | yes |
| <a name="input_asg_min_size"></a> [asg\_min\_size](#input\_asg\_min\_size) | The minimum size of the auto scaling group | `number` | n/a | yes |
| <a name="input_azs"></a> [azs](#input\_azs) | Availability zones mapped to permanent subnet numbers | `map(number)` | n/a | yes |
| <a name="input_enable_waf"></a> [enable\_waf](#input\_enable\_waf) | Flag to enable WAF | `bool` | `null` | no |
| <a name="input_environment"></a> [environment](#input\_environment) | The environment name | `string` | n/a | yes |
| <a name="input_instance_type"></a> [instance\_type](#input\_instance\_type) | The instance type for the compute module | `string` | n/a | yes |
| <a name="input_notification_recipients"></a> [notification\_recipients](#input\_notification\_recipients) | SNS subscription recipients indexed by logical name | `map(string)` | n/a | yes |
| <a name="input_project"></a> [project](#input\_project) | The project name | `string` | n/a | yes |
| <a name="input_region"></a> [region](#input\_region) | The AWS region | `string` | n/a | yes |
| <a name="input_vpc_cidr_block"></a> [vpc\_cidr\_block](#input\_vpc\_cidr\_block) | The CIDR block for the VPC | `string` | n/a | yes |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_alb_info"></a> [alb\_info](#output\_alb\_info) | Information about the ALB and associated resources |
| <a name="output_compute_info"></a> [compute\_info](#output\_compute\_info) | Information about the compute module |
| <a name="output_deployment_input_info"></a> [deployment\_input\_info](#output\_deployment\_input\_info) | Information about the deployment |
| <a name="output_observability_info"></a> [observability\_info](#output\_observability\_info) | Information about the observability module |
| <a name="output_private_subnets_info"></a> [private\_subnets\_info](#output\_private\_subnets\_info) | Private subnets keyed by AZ |
| <a name="output_public_subnets_info"></a> [public\_subnets\_info](#output\_public\_subnets\_info) | Public subnets keyed by AZ |
| <a name="output_vpc_info"></a> [vpc\_info](#output\_vpc\_info) | Extended information for the VPC |
<!-- END_TF_DOCS -->
