# AWS HA Web App: Terraform Capstone

[![Static Checks](https://github.com/kanutomay/terraform-aws-ha-webapp/actions/workflows/static-checks.yml/badge.svg?branch=main)](https://github.com/kanutomay/terraform-aws-ha-webapp/actions/workflows/static-checks.yml)
[![Terraform Plan](https://github.com/kanutomay/terraform-aws-ha-webapp/actions/workflows/terraform-plan.yml/badge.svg?event=pull_request)](https://github.com/kanutomay/terraform-aws-ha-webapp/actions/workflows/terraform-plan.yml)

Terraform deploys an HTTP web app across multiple Availability Zones (AZs),
demonstrating modular networking, load balancing, Auto Scaling, and monitoring.

![Application architecture](docs/architecture.png)

The diagram shows two AZs; the configuration accepts two to four. HTTPS is not
configured.

## Project capabilities

- **Architecture:** Modular VPC, regional NAT, public ALB, and private EC2
  instances across multiple AZs.
- **Security:** Optional WAF, SSM access, encrypted storage, and scoped GitHub
  OIDC permissions.
- **Resilience:** Auto Scaling, health checks, and instance replacement across
  AZs.
- **Monitoring:** CloudWatch alarms and dashboard, SNS notifications, and VPC
  and ALB logs.
- **CI:** Terraform validation, linting, security scanning, and PR plans with
  summaries.

## Design decisions

| Design decision | Rationale and trade-off |
|---|---|
| Regional NAT gateway | One gateway expands across AZs automatically, with no per-AZ gateways or route tables to manage. Billed per active AZ, so it simplifies operations but doesn't reduce cost. |
| Stable subnet assignments | Each AZ has an explicit, unique subnet number. Public subnets use numbers 0–3 and private subnets use the same numbers plus 4. Adding an AZ does not change existing CIDRs, provided existing assignments remain unchanged. The design supports up to four AZs. |
| Module-owned logging resources | Each log bucket lives in the module that produces the logs (ALB logs in `alb`, flow logs in `observability`), so ownership is clear and module dependencies stay one-way. |
| WAF enabled by default outside dev | Production-like environments get managed-rule protection by default, while dev avoids the cost unless `enable_waf` overrides it. |
| Route 53 alarms in `us-east-1` | Route 53 health-check metrics are published only in `us-east-1`, so the external-availability alarm and its SNS topic must live there whatever the deployment region. |
| SSM instead of SSH | IAM-controlled, audited access with no inbound management ports, bastion host or key pairs. Requires the SSM agent, an instance role and an outbound path (NAT). |
| One-way module dependencies | `network → alb → compute → observability`, wired only in the root, avoids circular references and keeps each module reusable on its own. |
| Independently managed S3 backend | State, versioning and locking live outside this stack, so `terraform destroy` can never delete its own state. Requires a one-time bootstrap of the bucket. |
| Keyless CI with a separate OIDC bootstrap | GitHub Actions assumes an AWS role through OIDC, so no long-lived keys are stored. The provider and role live in `bootstrap/github-oidc` with their own state, so destroying the stack can't remove CI access. Applied manually once by an administrator. |

## Repository

```text
.github/workflows/      Static checks and Terraform plan workflows
bootstrap/github-oidc/  OIDC provider and CI plan role (separate state)
docs/                   Architecture, dependency diagram, and selected evidence
envs/dev/               Dev root module, committed dev.tfvars, and deployment instructions
modules/network/        VPC, subnets, routes, NAT, and S3 endpoint
modules/alb/            Load balancer, access logs, and optional WAF
modules/compute/        Launch template, Auto Scaling, and instance role
modules/observability/  Flow logs, health check, alarms, and dashboard
scripts/                Docs generation, GitHub setup, and tests
validations/            Recorded validation evidence
```

See the [module dependency diagram](docs/terraform_modules_dependencies.png)
and [engineering notes](docs/engineering-notes.md).

## Deploy

Requires Terraform >= 1.11, AWS credentials with appropriate permissions, and a
separately managed S3 state bucket. Configure `AWS_PROFILE`,
`TF_VAR_notification_recipients`, inputs, and the backend as described in
[envs/dev/README.md](envs/dev/README.md).

```sh
cd envs/dev
terraform init -backend-config="bucket=<your-state-bucket>" \
  -backend-config="key=<your-state-key>" \
  -backend-config="region=<your-state-bucket-region>"
terraform fmt -check -recursive ../..
terraform validate
terraform plan -var-file=dev.tfvars
terraform apply -var-file=dev.tfvars
terraform destroy -var-file=dev.tfvars
```

Confirm SNS subscriptions before testing. The S3 state bucket is managed
separately and is not deleted by `terraform destroy`.

## CI/CD

The `main` ruleset requires the following checks, subject to the fork-PR
limitation described below:

| Workflow | What it does |
|---|---|
| Static Checks | Notification recipient tests, `terraform fmt` and `validate` (stack and bootstrap), TFLint, Trivy misconfiguration scan (HIGH/CRITICAL; accepted findings are ignored inline with a reason), and a terraform-docs drift check |
| Terraform Plan | After environment approval, authenticates to AWS through GitHub OIDC, runs `terraform plan` against the dev state, and posts a summary or failure notice on the pull request |

**Workflow diagrams:**

- Static checks: [Mermaid flow](docs/static-checks-flow.md) ·
  [PNG diagram](docs/static-checks-diagram.png)
- Terraform plan: [Mermaid flow](docs/terraform-plan-flow.md) ·
  [PNG diagram](docs/terraform-plan-diagram.png)

Security controls:

- **No stored AWS keys.** The plan job assumes an AWS role through GitHub OIDC.
  The trust policy matches this repository's immutable identity and the plan
  environment. Environment protection requires approval before the job runs.
- **Scoped permissions.** Custom policies grant the reads needed for the current
  infrastructure. The role can read the application state and manage its lock
  file; CI does not apply infrastructure changes. New resources may require
  additional read permissions.
- **Separate jobs.** The plan job has AWS OIDC access but no PR-write permission.
  A separate job posts a counts-only summary or a failure notice without AWS
  credentials.
- **Sensitive data.** Notification emails are masked in subsequent workflow logs,
  and resource addresses are omitted from the summary. State and saved plans can
  contain sensitive data and must be protected.
- **Fork pull requests skip the AWS plan.** A skipped required check may count as
  successful, so fork contributions need a separate plan-review process.
- **Supply chain.** All actions are pinned to commit SHAs and updated by
  Dependabot.
- **Protected `main`.** A ruleset restricts deletion and force pushes and requires
  a pull request and the configured checks. `CODEOWNERS` assigns all paths to the
  maintainer, so contributor PRs need maintainer review.

The `scripts/gen-docs.sh` script regenerates module documentation with the same
terraform-docs version and settings as CI. See
[bootstrap/github-oidc/README.md](bootstrap/github-oidc/README.md) for the
one-time AWS setup.

## Validation evidence

A dev deployment successfully provisioned and destroyed 54 Terraform-managed
resources. Manual testing demonstrated multi-AZ load balancing, automatic
instance replacement after application and instance failures, WAF request
blocking, CloudWatch alarm and recovery notifications, and S3 log delivery.

The CI plan role was also tested against running dev infrastructure: the plan
completed successfully with no managed-resource changes, and CloudTrail recorded
the OIDC role assumption.

Re-validated on 2026-12-09 after replacing ReadOnlyAccess with scoped policies:
no changes, and no access denials in CloudTrail.

- [Dashboard](docs/dashboard-validation.png): requests and healthy-target dips
  from an earlier run.
- [Alarm notification](docs/alarm-notification.png): healthy targets below
  minimum.
- [Recovery notification](docs/alarm-recovery.png): alarm returned to OK.
- [Empty-state CI run](docs/ci-empty-state/): plan proposed 54 creations.
- [Live-state CI run](docs/ci-live-state/): plan reported no changes.
- [IAM and CloudTrail validation](validations/ci-iam-cloudtrail-validation_20261207.log):
  role assumption and captured AWS responses. See the
  [latest logs](validations/ci-iam-cloudtrail-validation_20261209.log) for
  re-validation after replacing the ReadOnlyAccess policy.

See [validation results](docs/validation-results.md) for the test overview and
[validation artifacts](validations/dev/env/) for the full recorded logs.

## Cost and future work

EC2, ALB, regional NAT, and public IPv4 incur time-based charges. Data
processing, logging, storage, monitoring, WAF, and Route 53 may also incur
charges. Destroy after use and check for remaining resources.

Future work: an approval-gated apply workflow, Terraform tests, WAF logging,
ALB HTTPS, and additional environments. The external check monitors the ALB's
HTTP endpoint, not a custom domain or HTTPS journey.

## AI assistance

AI assistance was used to develop the recipient
[test script](scripts/tests/notification_recipients.sh) and improve
documentation. The tests run in CI on every pull request;
deployment and CI validation remain the maintainer's responsibility.

## License

This project is licensed under the [MIT License](LICENSE).
