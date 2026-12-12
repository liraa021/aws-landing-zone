# AWS Landing Zone — Terraform Enterprise Foundation

[![Terraform](https://img.shields.io/badge/Terraform-1.9+-623CE4?logo=terraform&logoColor=white)]()
[![Terragrunt](https://img.shields.io/badge/Terragrunt-0.60+-F4602C?logo=terragrunt&logoColor=white)]()
[![AWS](https://img.shields.io/badge/AWS-Multi--Account-FF9900?logo=amazon-aws&logoColor=white)]()
[![License](https://img.shields.io/badge/License-MIT-blue)]()

> **Fundação multi-conta AWS pronta para produção** — VPC, IAM, Security, Logging, Backup, Governança. Modular, testada, versionada, com drift detection automatizado.

---

## 🏗️ Arquitetura

```mermaid
graph TB
    subgraph ORG[AWS Organizations]
        MGMT[Management Account]
        LOG[Log Archive Account]
        AUDIT[Audit/Security Account]
        NET[Network Account]
        SHARED[Shared Services]
        
        subgraph WORKLOADS[Workloads OUs]
            PROD[Production OU]
            STAGING[Staging OU]
            DEV[Development OU]
            SANDBOX[Sandbox OU]
        end
    end
    
    MGMT -->|SCPs| WORKLOADS
    MGMT -->|Delegated Admin| AUDIT
    NET -->|TGW| WORKLOADS
    LOG -->|Centralized Logs| MGMT
    LOG -->|Centralized Logs| AUDIT
    LOG -->|Centralized Logs| NET
    LOG -->|Centralized Logs| WORKLOADS
```

---

## 📦 Módulos (Terraform + Terragrunt)

| Módulo | Descrição | Recursos Principais |
|--------|-----------|---------------------|
| `vpc` | VPC 3-tier (public, private, data) + TGW + VPC Endpoints (Gateway/Interface) | Multi-AZ, Flow Logs, DNS, IPv6 ready |
| `iam` | Identity Foundation — Permission Boundaries, OIDC Providers (GitHub, GitLab), IAM Roles for SAML, Access Analyzer | Least privilege, condition keys, tags |
| `security-hub` | Security Hub + GuardDuty + Config + Inspector + Macie centralizados | Auto-enable, finding aggregation, SNS/EventBridge |
| `logging` | CloudTrail (Org + Data events), Config, VPC Flow Logs, ELB/ALB Access Logs → S3 (Log Archive) + Athena | Lifecycle, encryption, partition projection |
| `backup` | AWS Backup Vault cross-account, Backup Plans (daily/weekly/monthly), Vault Lock (WORM), Restore testing | Cross-region copy, compliance reporting |
| `network-fw` | Network Firewall (managed + custom rules), Firewall Manager policies | TLS inspection, domain lists, Suricata |
| `control-tower` | Landing Zone via Control Tower + Customizations (CfCT) | Account Factory, Guardrails, Drift Detection |

---

## 🚀 Quick Start

### Pré-requisitos
- Terraform ≥ 1.9, Terragrunt ≥ 0.60
- AWS CLI configurado com perfil `management` (Management Account)
- GitHub OIDC Provider configurado no IAM (ver `docs/github-oidc.md`)

### Deploy Local (Teste)
```bash
# Clone com submódulos
git clone --recurse-submodules https://github.com/liraa021/aws-landing-zone.git
cd aws-landing-zone

# Init Terragrunt (baixa providers, configura backend S3+DynamoDB)
terragrunt run-all init --terragrunt-working-dir ./live/mgmt

# Plan todos os módulos da management account
terragrunt run-all plan --terragrunt-working-dir ./live/mgmt

# Apply (requer aprovação manual no GitHub Actions)
terragrunt run-all apply --terragrunt-working-dir ./live/mgmt
```

### Estrutura de Diretórios
```
aws-landing-zone/
├── modules/                 # Módulos Terraform reutilizáveis
│   ├── vpc/
│   ├── iam/
│   ├── security-hub/
│   ├── logging/
│   ├── backup/
│   ├── network-fw/
│   └── control-tower/
├── live/                    # Terragrunt environments (por conta/região)
│   ├── mgmt/               # Management Account
│   │   ├── _terragrunt.hcl
│   │   ├── vpc/
│   │   ├── iam/
│   │   └── ...
│   ├── log-archive/
│   ├── audit/
│   ├── network/
│   ├── shared/
│   └── workloads/          # Prod/Staging/Dev via account factories
├── test/                   # Terratest (Go) — testes de integração
│   ├── vpc_test.go
│   └── ...
├── .github/
│   └── workflows/          # CI/CD: validate, plan, apply, drift-detection
│       ├── terraform-validate.yml
│       ├── terraform-plan.yml
│       ├── terraform-apply.yml
│       └── drift-detection.yml
├── docs/
│   ├── architecture-decisions/  # ADRs (001-vpc-design.md, etc)
│   ├── github-oidc.md
│   └── runbooks/
└── renovate.json           # Atualização automática de providers/módulos
```

---

## 🔄 CI/CD (GitHub Actions)

| Workflow | Trigger | Ações |
|----------|---------|-------|
| `terraform-validate` | PR, push main | `fmt`, `validate`, `tflint`, `checkov`, `tfsec`, `kics` |
| `terraform-plan` | PR (label `plan`) | `plan` por módulo/conta, comenta no PR |
| `terraform-apply` | PR merged + approval | `apply` via Environment `production` (OIDC) |
| `drift-detection` | Schedule (diário 06h) | `plan -detailed-exitcode` → alerta Slack/Email se drift |

> **OIDC GitHub→AWS**: Sem chaves long-lived. `aws-actions/configure-aws-credentials` com `role-to-assume` por conta.

---

## 🧪 Testes

```bash
# Unit: Terraform validate + policy check (OPA)
make test-unit

# Integração: Terratest (deploy real em conta sandbox)
make test-integration

# Contrato: TFLint + Checkov + tfsec + KICS
make test-policy
```

---

## 📋 Governança & Compliance

- **SCPs** em `policies/scp/` — deny root, deny regions, deny public S3, require encryption
- **Config Rules** gerenciados + custom (Lambda) — `required-tags`, `encrypted-volumes`, `no-public-sg`
- **GuardDuty** — findings → Security Hub → EventBridge → Lambda auto-remediação (ex: revoke key)
- **Backup Compliance** — relatório diário via Lambda + Athena → S3 + SNS
- **Drift Detection** — Terraform plan diário → alerta se `% drift > 0`

---

## 📚 Documentação

- [Arquitetura de Decisão (ADRs)](docs/architecture-decisions/)
- [GitHub OIDC Setup](docs/github-oidc.md)
- [Runbooks de Incidente](docs/runbooks/)
- [Onboarding de Nova Conta](docs/account-onboarding.md)
- [Disaster Recovery Drill](docs/dr-drill.md)

---

## 🤝 Contribuindo

```bash
# 1. Fork + branch
git checkout -b feat/nome-da-feature

# 2. Pre-commit hooks (instala via `make install-hooks`)
pre-commit run --all-files

# 3. Testes passam
make test

# 4. PR com descrição + ADR se arquitetural
```

---

## 📄 Licença

MIT — veja [LICENSE](LICENSE).

---

> **Mantido por [Rodrigo Lira](https://github.com/liraa021)** — Cloud DevSecOps Engineer.  
> *Issues e PRs bem-vindos. Para dúvidas de arquitetura, abra Discussion.*