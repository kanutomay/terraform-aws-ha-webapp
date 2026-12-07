# Terraform Plan Workflow

```mermaid
flowchart TD
    PR["Pull request to main"] --> Static
    PR --> Origin{"Same-repository PR?"}

    subgraph GitHub["GitHub Actions"]
        Static["Static checks<br/>fmt, validate, TFLint,<br/>Trivy, terraform-docs"]
        Origin -->|Yes| Plan["Terraform plan job<br/>OIDC permission"]
        Origin -->|No: fork| Skip["Skip AWS plan and comment"]
        OIDC["GitHub OIDC token"]

        Plan -->|Successful plan:<br/>counts only| Comment["PR comment job<br/>PR-write permission"]
        Comment --> PRComment["Create or update<br/>PR summary comment"]
    end

    subgraph AWS["AWS account"]
        STS["AWS STS<br/>AssumeRoleWithWebIdentity"]
        Role["Scoped PR-plan IAM role"]
        State["S3 application state<br/>and lock file"]
        Infra["Application infrastructure"]
    end

    Plan -->|Request token| OIDC
    OIDC -->|Assume role| STS
    Role -->|Trust and permissions| STS
    STS -->|Temporary credentials| Plan
    Plan -->|Read state;<br/>manage lock| State
    Plan -->|Read and refresh| Infra
```
