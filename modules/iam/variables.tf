# IAM Module Variables

variable "name" {
  description = "Nome base para recursos (ex: 'mgmt', 'prod', 'shared')"
  type        = string
}

variable "environment" {
  description = "Ambiente (mgmt, log-archive, audit, network, shared, prod, staging, dev, sandbox)"
  type        = string
  validation {
    condition     = contains(["mgmt", "log-archive", "audit", "network", "shared", "prod", "staging", "dev", "sandbox"], var.environment)
    error_message = "Environment deve ser um dos valores válidos"
  }
}

variable "enable_github_oidc" {
  description = "Criar OIDC Provider e Role para GitHub Actions"
  type        = bool
  default     = true
}

variable "github_oidc_subjects" {
  description = "Lista de subjects GitHub OIDC permitidos (ex: ['repo:liraa021/*:*'])"
  type        = list(string)
  default     = ["repo:liraa021/*:*"]
}

variable "github_oidc_policy_statements" {
  description = "Statements de policy para a role GitHub Actions (JSON)"
  type        = list(any)
  default = [
    {
      Sid    = "AllowTerraformPlan"
      Effect = "Allow"
      Action = [
        "ec2:*",
        "elasticloadbalancing:*",
        "autoscaling:*",
        "cloudwatch:*",
        "logs:*",
        "sns:*",
        "sqs:*",
        "s3:*",
        "iam:PassRole",
        "kms:*",
        "secretsmanager:*",
        "ssm:*",
        "rds:*",
        "route53:*",
        "acm:*",
        "cloudfront:*",
        "wafv2:*",
        "shield:*",
        "guardduty:*",
        "securityhub:*",
        "config:*",
        "organizations:Describe*",
        "organizations:List*"
      ]
      Resource = "*"
    },
    {
      Sid    = "DenyDangerous"
      Effect = "Deny"
      Action = [
        "iam:*",
        "organizations:*",
        "account:*",
        "billing:*"
      ]
      Resource = "*"
    }
  ]
}

variable "terraform_execution_principals" {
  description = "ARNs dos principals que podem assumir a role Terraform (ex: role de CI/CD, usuário)"
  type        = list(string)
  default     = []
}

variable "terraform_execution_external_id" {
  description = "External ID para a role Terraform (segurança adicional)"
  type        = string
  default     = "terraform-execution"
}

variable "read_only_principals" {
  description = "ARNs dos principals que podem assumir a role ReadOnly"
  type        = list(string)
  default     = []
}

variable "enable_access_analyzer" {
  description = "Habilitar IAM Access Analyzer (Organization + Account)"
  type        = bool
  default     = true
}

variable "common_tags" {
  description = "Tags comuns aplicadas a todos os recursos"
  type        = map(string)
  default     = {}
}