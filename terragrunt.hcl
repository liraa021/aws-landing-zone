# Root Terragrunt Configuration
# Configura backend remoto (S3 + DynamoDB), providers, e configurações globais

locals {
  account_id = aws.get_account_id()
  region     = "us-east-1"
}

# ============================================================
# Remote State Backend (S3 + DynamoDB Locking)
# ============================================================
remote_state {
  backend = "s3"
  generate = {
    path      = "backend.tf"
    if_exists = "overwrite_terragrunt"
  }
  config = {
    bucket         = "tfstate-${local.account_id}-${local.region}"
    key            = "${path_relative_to_include()}/terraform.tfstate"
    region         = local.region
    encrypt        = true
    dynamodb_table = "tfstate-lock-${local.account_id}-${local.region}"
    # Opcional: KMS key para criptografia adicional
    # kms_key_id = "arn:aws:kms:${local.region}:${local.account_id}:key/xxx"
  }
}

# ============================================================
# Provider Configuration (gerado automaticamente)
# ============================================================
generate "provider" {
  path      = "provider.tf"
  if_exists = "overwrite_terragrunt"
  contents  = <<EOF
terraform {
  required_version = ">= 1.9"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
    tls = {
      source  = "hashicorp/tls"
      version = "~> 4.0"
    }
  }
}

provider "aws" {
  region = "${local.region}"
  
  default_tags {
    tags = {
      ManagedBy   = "Terragrunt"
      Repository  = "aws-landing-zone"
      AccountId   = "${local.account_id}"
    }
  }
  
  # Assume role se não for a conta atual (para cross-account)
  # assume_role {
  #   role_arn = "arn:aws:iam::${local.account_id}:role/TerraformExecutionRole"
  # }
}

provider "random" {}
provider "tls" {}
EOF
}

# ============================================================
# Common Inputs para todos os módulos
# ============================================================
inputs = merge(
  {
    environment = "mgmt"  # Sobrescrito em live/*/terragrunt.hcl
    name        = "landing-zone"
    common_tags = {
      ManagedBy   = "Terragrunt"
      Repository  = "aws-landing-zone"
      Environment = "mgmt"
      Owner       = "platform-team"
      CostCenter  = "engineering"
    }
  },
  # Carrega variáveis de ambiente se existirem
  yamldecode(file("${get_env("HOME", "")}/.terragrunt-vars.yaml"))
)