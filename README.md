# AWS Landing Zone

[![Terraform](https://img.shields.io/badge/Terraform-1.9+-7B42BC?logo=terraform)](https://terraform.io/)
[![Terragrunt](https://img.shields.io/badge/Terragrunt-0.65+-7B42BC?logo=terragrunt)](https://terragrunt.gruntwork.io/)
[![Build Status](https://github.com/liraa021/aws-landing-zone/actions/workflows/ci.yml/badge.svg)](https://github.com/liraa021/aws-landing-zone/actions)
[![License](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![TFSEC](https://github.com/liraa021/aws-landing-zone/actions/workflows/security.yml/badge.svg)](https://github.com/liraa021/aws-landing-zone/actions/workflows/security.yml)

**Enterprise-grade AWS Landing Zone with Terraform/Terragrunt, GitHub Actions CI/CD, Terratest, and Drift Detection.**

A production-ready, multi-account AWS Landing Zone implementing AWS Well-Architected Framework, Security Hub standards, and enterprise governance patterns.

## ✨ Features

| Capability | Implementation |
|---|---|
| **Multi-Account Structure** | Organizations, SCPs, IAM Identity Center, Control Tower integration |
| **Network Foundation** | Multi-region VPC, Transit Gateway, PrivateLink, Network Firewall |
| **Security Baseline** | Security Hub, GuardDuty, Config, IAM Access Analyzer, Macie |
| **Identity & Access** | IAM Identity Center, ABAC, Permission Boundaries, Cross-account roles |
| **Logging & Monitoring** | CloudTrail, Config, Security Hub, CloudWatch, OpenTelemetry |
| **Cost Governance** | Cost Explorer, Budgets, Savings Plans, CUR, Tagging enforcement |
| **Drift Detection** | Automated drift detection with alerts and remediation |
| **Compliance** | CIS Benchmarks, PCI-DSS, LGPD/GDPR ready |

## 🏗️ Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                    AWS Organizations                        │
├─────────────────────────────────────────────────────────────┤
│  Management (Root)                                          │
│  ├── Security (Security Hub, GuardDuty, Config, IAM)       │
│  ├── Log Archive (CloudTrail, Config, Flow Logs)           │
│  ├── Network (Transit Gateway, Firewall, DNS)              │
│  ├── Shared Services (ECR, S3, Route53, ACM)               │
│  └── Workloads                                              │
│      ├── Production (Multi-AZ, Multi-Region)               │
│      ├── Staging                                            │
│      └── Development                                        │
└─────────────────────────────────────────────────────────────┘
```

## 🚀 Quick Start

### Prerequisites

- Terraform >= 1.9
- Terragrunt >= 0.65
- AWS CLI v2 configured with appropriate permissions
- Go 1.23+ (for Terratest)

### Deployment

```bash
# 1. Clone and configure
git clone https://github.com/liraa021/aws-landing-zone.git
cd aws-landing-zone

# 2. Configure accounts in terragrunt.hcl
cp terragrunt.hcl.example terragrunt.hcl
# Edit: account_ids, regions, organizational_units

# 3. Deploy management account (run from live/mgmt)
cd live/mgmt
terragrunt run-all apply

# 4. Deploy workload accounts
cd ../workloads/production
terragrunt apply

# 5. Verify drift detection
cd ../../..
make drift-check
```

## 📁 Project Structure

```
aws-landing-zone/
├── .github/
│   └── workflows/
│       ├── ci.yml              # CI pipeline
│       ├── drift-detection.yml # Scheduled drift detection
│       └── release.yml         # Module releases
├── live/                       # Live environments (Terragrunt)
│   ├── mgmt/                   # Management account
│   │   ├── control-tower/
│   │   ├── iam/
│   │   ├── logging/
│   │   ├── network-fw/
│   │   ├── security-hub/
│   │   └── vpc/
│   ├── network/                # Network account
│   ├── security/               # Security account
│   ├── shared/                 # Shared services
│   └── workloads/              # Workload accounts
│       ├── production/
│       ├── staging/
│       └── development/
├── modules/                    # Reusable Terraform modules
│   ├── backup/
│   ├── control-tower/
│   ├── iam/
│   ├── logging/
│   ├── network-fw/
│   ├── security-hub/
│   └── vpc/
├── test/                       # Terratest integration tests
│   └── vpc_test.go
├── docs/
│   ├── architecture-decisions/
│   │   └── 001-vpc-design.md
│   └── runbooks/
├── terragrunt.hcl              # Root Terragrunt config
├── renovate.json               # Dependency updates
├── .terraform-docs.yml         # Documentation generation
├── .tflint.hcl                 # Linting rules
└── Makefile
```

## 🧪 Testing

```bash
# Unit tests (module validation)
make test

# Integration tests (requires AWS credentials)
make test-integration

# Terratest (full deployment validation)
go test -v ./test/...

# Security scanning
make security-scan

# Drift detection
make drift-check
```

## 📦 Module Documentation

Each module includes auto-generated documentation:

```bash
# Generate docs for all modules
make docs

# Or for specific module
cd modules/vpc && terraform-docs markdown table --output-file README.md .
```

## 🔒 Security & Compliance

- **tfsec** - Static analysis for security issues
- **Checkov** - Policy-as-code validation
- **TFLint** - Terraform linting
- **OPA** - Policy-as-code for custom rules
- **Terratest** - Infrastructure integration tests
- **Drift Detection** - Automated daily scans with alerts

## 📚 Architecture Decision Records (ADRs)

| ADR | Title | Status |
|---|---|---|
| [001](docs/architecture-decisions/001-vpc-design.md) | VPC Design: Multi-AZ, /16 per account | Accepted |
| 002 | Transit Gateway vs VPC Peering | Proposed |
| 003 | Centralized vs Distributed Logging | Accepted |
| 004 | Cross-Account IAM Roles Pattern | Accepted |

## 🛠️ Development

```bash
# Install dependencies
make deps

# Format code
make fmt

# Lint
make lint

# Run all checks
make check

# Generate docs
make docs
```

## 📦 Release Process

Modules are versioned independently using semantic versioning:

```bash
# Tag a module release
git tag -a modules/vpc/v1.2.0 -m "vpc: add IPv6 support"
git push origin modules/vpc/v1.2.0
```

## 📄 License

MIT License - see [LICENSE](LICENSE) for details.

## 👤 Author

**Rodrigo Lira** — Cloud Engineer | Platform Engineer | SRE
- LinkedIn: [linkedin.com/in/liraa021](https://linkedin.com/in/liraa021)
- Email: rodrigolira94@gmail.com
- GitHub: [@liraa021](https://github.com/liraa021)

## 🙏 Acknowledgments

- [AWS Landing Zone Accelerator](https://github.com/awslabs/landing-zone-accelerator-on-aws)
- [Terraform AWS Modules](https://github.com/terraform-aws-modules)
- [Gruntwork Terragrunt](https://terragrunt.gruntwork.io/)
- [Terratest](https://terratest.gruntwork.io/)