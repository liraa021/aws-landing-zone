# Management Account Terragrunt Configuration
# Inclui configuração raiz e define variáveis específicas da conta

include "root" {
  path = find_in_parent_folders("terragrunt.hcl")
}

locals {
  account_name = "mgmt"
  account_id   = "111111111111"  # Substituir pelo ID real
  region       = "us-east-1"
}

inputs = merge(
  include.root.inputs,
  {
    environment = local.account_name
    common_tags = {
      Environment = local.account_name
      AccountId   = local.account_id
      AccountName = "Management"
    }
  }
)