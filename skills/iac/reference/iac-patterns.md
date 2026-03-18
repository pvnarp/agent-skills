# Infrastructure as Code Patterns Reference

Quick-reference tables and decision trees for IaC design decisions.

## Tool Comparison

| Feature | Terraform | Pulumi | CDK | CloudFormation | Crossplane |
|---------|-----------|--------|-----|---------------|------------|
| Language | HCL | Python, TypeScript, Go, Java, C# | TypeScript, Python, Java, C#, Go | YAML/JSON | YAML (K8s manifests) |
| State management | Self-managed (S3, GCS, TFC) | Pulumi Cloud or self-managed | CloudFormation-managed | AWS-managed | Kubernetes etcd |
| Multi-cloud | Yes | Yes | AWS only | AWS only | Yes |
| Learning curve | Low-medium | Low (if you know the language) | Medium | Medium-high | High |
| Ecosystem/providers | Largest (5000+) | Good (via Terraform bridge) | AWS-complete | AWS-complete | Growing |
| Testing | `terraform test`, Terratest | Native unit testing | CDK assertions | CloudFormation linter | K8s testing tools |
| Drift detection | `terraform plan` | `pulumi preview` | CloudFormation drift | CloudFormation drift | Continuous reconciliation |
| Secret handling | Sensitive variables, SOPS | Built-in encryption | SSM/Secrets Manager refs | SSM/Secrets Manager refs | External secrets operator |
| Import existing | `terraform import` | `pulumi import` | `cdk import` | Import resources | Observe-only resources |
| Cost | Free (open source), paid cloud | Free tier, paid for teams | Free | Free | Free |

### Decision Tree

```
Already using Kubernetes heavily?
  YES → Consider Crossplane for infrastructure-as-K8s-resources
  NO  →
    AWS only?
      YES → Team prefers YAML? → CloudFormation
            Team prefers real language? → CDK
      NO  →
        Team wants general-purpose language?
          YES → Pulumi
          NO  → Terraform (largest ecosystem, most hiring pool)
```

## State Management Strategies

### Remote Backend Comparison

| Backend | Provider | Locking | Encryption | Cost | Best For |
|---------|----------|---------|-----------|------|----------|
| S3 + DynamoDB | AWS | DynamoDB table | SSE-S3/KMS | Low | AWS-native teams |
| GCS | GCP | Built-in | Default encryption | Low | GCP-native teams |
| Azure Blob | Azure | Built-in lease | Default encryption | Low | Azure-native teams |
| Terraform Cloud | HashiCorp | Built-in | Built-in | Free tier, then paid | Teams wanting managed solution |
| Consul | HashiCorp | Built-in | TLS | Self-hosted cost | On-prem, existing Consul |
| pg (PostgreSQL) | Self-hosted | Advisory locks | TLS + disk encryption | DB cost | Teams with existing Postgres |

### Workspace vs Directory Separation

| Approach | When to Use | Pros | Cons |
|----------|------------|------|------|
| **Workspaces** | Same config, different params (dev/staging/prod) | Less code duplication, single config | Shared state backend, blast radius concerns |
| **Directory separation** | Different environments need different resources | Full isolation, independent state | Code duplication, harder to keep in sync |
| **Terragrunt** | Many environments, want DRY + isolation | Best of both worlds, dependency management | Extra tool, learning curve |

### State Isolation Rules

```
Production state MUST be isolated from non-production.
Never share a state file across environments.
Use separate backends or separate keys per environment.

Recommended key pattern:
  {project}/{environment}/{component}.tfstate

Example:
  myapp/production/network.tfstate
  myapp/production/services.tfstate
  myapp/staging/network.tfstate
```

## Module Structure Patterns

### Flat Module

```
modules/
  vpc/
    main.tf
    variables.tf
    outputs.tf
```

Best for: Simple, single-purpose resources. Most modules should be flat.

### Nested Module

```
modules/
  service/
    main.tf
    variables.tf
    outputs.tf
    modules/
      iam/
      security-group/
      load-balancer/
```

Best for: Complex resources with tightly-coupled sub-components. Use sparingly.

### Registry-Style Module

```
terraform-aws-vpc/
  main.tf
  variables.tf
  outputs.tf
  versions.tf
  examples/
    simple/
    complete/
  modules/
    subnets/
    nat-gateway/
  test/
```

Best for: Shared modules across teams or organizations.

### Module Design Rules

| Rule | Why |
|------|-----|
| One purpose per module | Easier to test, reuse, and reason about |
| All inputs via variables | No hardcoded values inside modules |
| All outputs explicitly defined | Consumers know what's available |
| Sensible defaults | Works for dev out of the box, override for prod |
| Version pinned sources | `source = "git::...?ref=v1.2.3"` |
| No providers inside modules | Let the caller configure providers |
| Validate inputs | Use `validation` blocks on variables |

## Common Resource Patterns

| Resource | AWS | GCP | Azure | Key Config |
|----------|-----|-----|-------|-----------|
| VPC/Network | `aws_vpc` + `aws_subnet` | `google_compute_network` + `google_compute_subnetwork` | `azurerm_virtual_network` + `azurerm_subnet` | CIDR planning, public/private separation |
| Load Balancer | `aws_lb` (ALB/NLB) | `google_compute_forwarding_rule` | `azurerm_lb` | Health checks, target groups, SSL certs |
| Database (relational) | `aws_rds_instance` | `google_sql_database_instance` | `azurerm_postgresql_server` | Multi-AZ, backup retention, instance size |
| Cache | `aws_elasticache_cluster` | `google_redis_instance` | `azurerm_redis_cache` | Node type, cluster mode, eviction policy |
| Queue | `aws_sqs_queue` | `google_pubsub_topic` | `azurerm_servicebus_queue` | DLQ, visibility timeout, retention |
| Object Storage | `aws_s3_bucket` | `google_storage_bucket` | `azurerm_storage_account` | Versioning, encryption, lifecycle rules |
| DNS | `aws_route53_record` | `google_dns_record_set` | `azurerm_dns_a_record` | TTL, failover, health checks |
| Container Service | `aws_ecs_service` | `google_cloud_run_service` | `azurerm_container_group` | CPU/memory, scaling, networking |

## Drift Detection and Remediation

### Detection Methods

| Method | Frequency | Tooling |
|--------|-----------|---------|
| `terraform plan` in CI | Every PR + scheduled (daily) | CI pipeline + Slack/email notification |
| CloudFormation drift detection | On-demand or scheduled | AWS Console or API |
| Continuous reconciliation | Always | Crossplane, AWS Config |
| Custom scripts | Scheduled | API calls comparing expected vs actual state |

### Remediation Decision Tree

```
Drift detected
  │
  ├─ Was the manual change intentional?
  │    YES → Update IaC code to match reality
  │          Run plan to verify no further changes
  │    NO  → Apply IaC to restore desired state
  │          Investigate who/what made the change
  │
  └─ Is the drift in a critical resource?
       YES → Investigate immediately, don't auto-remediate
       NO  → Queue for next maintenance window
```

### Prevention

- Enforce "no console changes" policy
- Use SCPs/IAM policies to restrict manual changes in production
- Tag manually-created resources for identification
- Run drift detection on a schedule (daily minimum for prod)

## Secrets in IaC

### Do This

| Approach | Implementation | When |
|----------|---------------|------|
| Environment variables | `TF_VAR_db_password` set in CI | Simple secrets, CI/CD pipelines |
| Secret manager data source | `data.aws_secretsmanager_secret_version` | Runtime secrets for applications |
| SOPS encrypted files | `.enc.yaml` files in repo, decrypted at apply | Secrets that must live in repo |
| Vault provider | `vault_generic_secret` data source | Existing Vault infrastructure |
| CI/CD secrets | GitHub Secrets, GitLab CI variables | Pipeline-only secrets |

### Do NOT Do This

| Anti-Pattern | Risk |
|-------------|------|
| Plaintext in `.tf` files | Visible in repo history forever |
| Plaintext in `.tfvars` | Often accidentally committed |
| Plaintext in state file without encryption | State contains all values including secrets |
| `ARG` or `ENV` in Dockerfiles for secrets | Visible in image layers |
| Hardcoded in module defaults | Shared across all consumers |
| Committed `.env` files | In git history permanently |

### State File Security

```
State files contain ALL resource attributes, including secrets.
Always:
  - Encrypt state at rest (S3 SSE, GCS default encryption)
  - Restrict access to state backend (IAM policies)
  - Enable versioning on state bucket (recovery from corruption)
  - Never commit state files to git
  - Never share state files via chat/email
```

## Tagging Strategy

### Required Tags (Minimum Set)

| Tag Key | Purpose | Example Values |
|---------|---------|---------------|
| `Environment` | Identify environment | `production`, `staging`, `dev` |
| `Project` | Cost allocation, grouping | `order-service`, `platform` |
| `Owner` | Contact for questions | `team-platform`, `jane.doe` |
| `ManagedBy` | How it was created | `terraform`, `pulumi`, `manual` |

### Recommended Tags

| Tag Key | Purpose | Example Values |
|---------|---------|---------------|
| `CostCenter` | Finance attribution | `engineering`, `cc-1234` |
| `DataClassification` | Security, compliance | `public`, `internal`, `confidential` |
| `Backup` | Backup policy | `daily`, `weekly`, `none` |
| `ExpiresAt` | Auto-cleanup for temporary resources | `2025-06-01` |

### Terraform Tagging Pattern

```hcl
locals {
  common_tags = {
    Environment = var.environment
    Project     = var.project
    Owner       = var.owner
    ManagedBy   = "terraform"
  }
}

resource "aws_instance" "example" {
  # ...
  tags = merge(local.common_tags, {
    Name = "${var.project}-${var.environment}-web"
    Role = "web-server"
  })
}
```

### Tag Enforcement

| Method | Scope | How |
|--------|-------|-----|
| Terraform `validation` | Per variable | Validate tag values against allowed list |
| AWS SCP | Organization-wide | Deny resource creation without required tags |
| AWS Config Rules | Account-level | Flag non-compliant resources |
| tflint rules | Pre-commit | Check for required tags before plan |
| OPA/Conftest | CI pipeline | Policy-as-code validation |
