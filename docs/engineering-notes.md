# Engineering Notes

These notes summarize design choices and lessons from building the capstone.
See [validation results](validation-results.md) for what was actually observed.

## Module boundaries and data flow

- The root module composes network, ALB, compute, and observability modules.
  Child modules expose outputs that the root passes to other modules as inputs;
  Terraform uses those references to build its dependency graph.
- Security groups and log buckets live with the components that own them.
  This avoids separate modules that would only wrap individual resources.
- The ALB is one regional load balancer using public subnets in multiple AZs,
  rather than a separate load balancer per AZ.

## Networking

- Subnet CIDRs are derived from the VPC CIDR using `cidrsubnet`: public offsets
  start at zero and private offsets at four. This avoids hardcoding a subnet for
  each AZ, but the offset depends on the AZ's position in the input list.
  Reordering that list can change CIDRs and force subnet replacement, even
  though the resources are keyed by AZ.
- A regional NAT gateway in automatic mode simplifies outbound connectivity
  compared with managing zonal gateways and their addresses individually. Check
  regional support and charges before deploying. An S3 gateway endpoint is
  associated with the private route table.

## Compute and operations

- Instances accept HTTP from the ALB security group and use Systems Manager
  instead of inbound SSH. Session Manager still needs suitable IAM permissions
  and network connectivity.
- User data obtains an IMDSv2 token before reading the instance ID and AZ, then
  creates the page before starting Apache. The launch template requires
  IMDSv2. Bootstrap failures can prevent targets from becoming healthy.
- The ASG uses ELB health checks and a launch-template version reference with a
  rolling instance refresh. Its tags explicitly propagate to instances; provider
  default tags on the ASG alone do not automatically propagate to instances.

## Configuration and monitoring

- `coalesce` allows an explicit WAF override while defaulting to enabled outside
  dev. Unlike `try`, it selects a fallback when the first value is `null`.
- Terraform variable files take precedence over `TF_VAR_` environment variables.
  Leave `notification_recipients` out of `dev.tfvars` when supplying
  `TF_VAR_notification_recipients` instead.
- ALB-generated and target-generated 5xx metrics identify different failure
  sources. A healthy-target alarm complements the unhealthy-target alarm, and
  the dashboard shows ASG desired and in-service capacity.
- Route 53 health-check metrics and their alarm use `us-east-1`. Deployments in
  other regions create an additional SNS topic there; each email subscription
  must be confirmed. The check covers the ALB's HTTP endpoint, not HTTPS or a
  custom-domain user journey.
- The S3 backend is managed separately from application resources. Its
  versioning and access controls must be configured separately. Log buckets
  use `force_destroy` in dev; nonempty buckets outside dev can block destroy.

## Sensitive notification recipients

The original list used email addresses as SNS subscription `for_each` keys.
Terraform permits sensitive lists, but sensitive values cannot be used as
`for_each` identifiers because those identifiers appear in resource addresses.
The current sensitive `notification_recipients` map separates stable, public
logical keys from email values. The module uses `nonsensitive` only on the keys
for `for_each`; it passes the corresponding sensitive values as SNS endpoints.
Keys must not contain email addresses or other sensitive information. Changing
a key changes the resource address and can replace a subscription.

The plan workflow also masks each email in subsequent GitHub Actions logs as
defense in depth. Neither Terraform's sensitive marking nor log masking encrypts
or removes addresses from state, saved plans, AWS, or past logs. Protect those
artifacts and confirm any new SNS subscriptions.

## CI and IAM

- GitHub Actions uses OIDC instead of stored AWS access keys. The plan role
  has custom read policies and access to the application state and lock file.
- AWS authentication and PR commenting run in separate jobs. Only a
  counts-only plan summary passes between them.
- Testing the role against live state exposed provider read permissions that
  were not apparent from the configuration alone. CloudTrail helped identify
  the missing actions; the policies will need maintenance as the stack changes.

## Follow-up

Potential improvements include a maintained Terraform test suite, WAF logging,
HTTPS, an approval-gated apply workflow, and additional environments. The module
reference sections are generated with terraform-docs; regeneration instructions
are in the [dev root README](../envs/dev/README.md).
