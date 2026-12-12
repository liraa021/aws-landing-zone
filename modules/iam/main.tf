# IAM Module — Identity Foundation
# Permission Boundaries, OIDC Providers, Roles, Access Analyzer

terraform {
  required_version = ">= 1.9"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    tls = {
      source  = "hashicorp/tls"
      version = "~> 4.0"
    }
  }
}

# ============================================================
# OIDC Provider (GitHub Actions, GitLab CI)
# ============================================================
resource "aws_iam_openid_connect_provider" "github" {
  count = var.enable_github_oidc ? 1 : 0
  url             = "https://token.actions.githubusercontent.com"
  client_id_list  = ["sts.amazonaws.com"]
  thumbprint_list = data.tls_certificate.github.certificates[0].sha1_fingerprint
  tags            = var.common_tags
}

data "tls_certificate" "github" {
  count = var.enable_github_oidc ? 1 : 0
  url = "https://token.actions.githubusercontent.com"
}

# ============================================================
# Permission Boundary (for all roles)
# ============================================================
resource "aws_iam_policy" "permission_boundary" {
  name        = "${var.environment}-${var.name}-permission-boundary"
  description = "Permission boundary for all roles in ${var.environment}"
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "DenyDangerousActions"
        Effect = "Deny"
        Action = [
          "iam:CreatePolicyVersion",
          "iam:DeletePolicyVersion",
          "iam:AttachRolePolicy",
          "iam:PutRolePolicy",
          "iam:DeleteRolePolicy",
          "iam:CreateRole",
          "iam:DeleteRole",
          "iam:UpdateAssumeRolePolicy",
          "organizations:*",
          "account:*",
          "billing:*"
        ]
        Resource = "*"
        Condition = {
          StringNotEquals = {
            "aws:PrincipalTag/ManagedBy" = "Terraform"
          }
        }
      },
      {
        Sid    = "AllowReadOnly"
        Effect = "Allow"
        Action = [
          "sts:GetCallerIdentity",
          "ec2:Describe*",
          "s3:Get*",
          "s3:List*",
          "cloudwatch:Get*",
          "cloudwatch:List*",
          "logs:Get*",
          "logs:List*"
        ]
        Resource = "*"
      }
    ]
  })
  tags = var.common_tags
}

# ============================================================
# IAM Roles for Cross-Account Access (Terraform, CI/CD)
# ============================================================
resource "aws_iam_role" "terraform_execution" {
  name = "${var.environment}-${var.name}-terraform-execution"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          AWS = var.terraform_execution_principals
        }
        Action = "sts:AssumeRole"
        Condition = {
          StringEquals = {
            "sts:ExternalId" = var.terraform_execution_external_id
          }
        }
      }
    ]
  })
  permissions_boundary = aws_iam_policy.permission_boundary.arn
  tags = var.common_tags
}

resource "aws_iam_role_policy_attachment" "terraform_execution" {
  role       = aws_iam_role.terraform_execution.name
  policy_arn = "arn:aws:iam::aws:policy/AdministratorAccess"
  # NOTE: Em produção, usar policy customizada com least privilege
}

# ============================================================
# GitHub Actions OIDC Role
# ============================================================
resource "aws_iam_role" "github_actions" {
  count = var.enable_github_oidc ? 1 : 0
  name = "${var.environment}-${var.name}-github-actions"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Federated = aws_iam_openid_connect_provider.github[0].arn
        }
        Action = "sts:AssumeRoleWithWebIdentity"
        Condition = {
          StringLike = {
            "token.actions.githubusercontent.com:sub" = var.github_oidc_subjects
          }
          StringEquals = {
            "token.actions.githubusercontent.com:aud" = "sts.amazonaws.com"
          }
        }
      }
    ]
  })
  permissions_boundary = aws_iam_policy.permission_boundary.arn
  tags = var.common_tags
}

resource "aws_iam_role_policy" "github_actions" {
  count = var.enable_github_oidc ? 1 : 0
  name = "${var.environment}-${var.name}-github-actions-policy"
  role = aws_iam_role.github_actions[0].id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = var.github_oidc_policy_statements
  })
}

# ============================================================
# Read-Only Role (para auditoria, security team)
# ============================================================
resource "aws_iam_role" "read_only" {
  name = "${var.environment}-${var.name}-read-only"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          AWS = var.read_only_principals
        }
        Action = "sts:AssumeRole"
      }
    ]
  })
  permissions_boundary = aws_iam_policy.permission_boundary.arn
  tags = var.common_tags
}

resource "aws_iam_role_policy_attachment" "read_only" {
  role       = aws_iam_role.read_only.name
  policy_arn = "arn:aws:iam::aws:policy/ReadOnlyAccess"
}

# ============================================================
# IAM Access Analyzer (Organization level)
# ============================================================
resource "aws_accessanalyzer_analyzer" "org" {
  count = var.enable_access_analyzer ? 1 : 0
  analyzer_name = "${var.environment}-${var.name}-access-analyzer"
  type          = "ORGANIZATION"
  tags          = var.common_tags
}

# ============================================================
# Account-Level Access Analyzer (para conta atual)
# ============================================================
resource "aws_accessanalyzer_analyzer" "account" {
  count = var.enable_access_analyzer ? 1 : 0
  analyzer_name = "${var.environment}-${var.name}-account-analyzer"
  type          = "ACCOUNT"
  tags          = var.common_tags
}