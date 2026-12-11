# Static Checks Workflow

```mermaid
flowchart TD
    PR["Pull request to main"] --> Checkout
    Push["Push to main<br/>(subject to path filters)"] --> Checkout

    subgraph Static["Static checks job"]
        Checkout["Checkout code"] --> Recipients["Test notification recipients"]
        Recipients --> SetupTF["Set up Terraform"]
        SetupTF --> Format["Terraform format check"]
        Format --> Validate["Initialize and validate<br/>application and bootstrap"]
        Validate --> TFLint["TFLint"]
        TFLint --> Trivy["Trivy configuration scan"]
        Trivy --> Docs["Verify generated Terraform docs"]
        Docs -->|Success| Pass["Check passed"]
        Docs -->|Failure| Diff["Show documentation diff"]
        Diff --> Fail["Check failed"]
    end
```

Failures in earlier steps also fail the check. The job does not require AWS
credentials.
