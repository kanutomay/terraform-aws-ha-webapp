# Terraform Plan Workflow

```mermaid
flowchart TD
    PR["Pull request to main"] --> Static
    PR --> Origin{"Same-repository PR?"}

    subgraph GitHub["GitHub Actions"]
        Static["Static checks<br/>recipient tests, fmt, validate,<br/>TFLint, Trivy, terraform-docs"]
        Origin -->|Yes| Approval["Environment protection<br/>manual approval"]
        Approval --> Plan["Terraform plan job<br/>OIDC permission"]
        Origin -->|No: fork| Skip["Skip AWS plan and comment"]
        OIDC["GitHub OIDC token"]

        Plan -->|Success: counts only<br/>Failure: status and run link| Comment["PR comment job<br/>PR-write permission"]
        Comment --> PRComment["Create or update<br/>PR comment"]
    end

    subgraph AWS["AWS account"]
        STS["AWS STS<br/>AssumeRoleWithWebIdentity"]
        Role["Scoped PR-plan IAM role"]
        IdP["IAM OIDC provider"]
        State["S3 application state<br/>and lock file"]
        Infra["Application infrastructure"]
    end

    Plan -->|Request token| OIDC
    OIDC -->|JWT| Plan
    Plan -->|Assume role with Web Identity| STS
    STS -->|Validate trust policy| Role
    STS -->|Validate token| IdP
    STS -->|Temporary credentials| Plan
    Plan -->|Read state;<br/>manage lock| State
    Plan -->|Read and refresh| Infra
```
