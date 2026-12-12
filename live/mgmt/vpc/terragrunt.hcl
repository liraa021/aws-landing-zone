# VPC Module - Management Account
# VPC para a conta de gerenciamento (Management Account)

terraform {
  source = "../../../modules/vpc"
}

include "root" {
  path = find_in_parent_folders("_terragrunt.hcl")
}

inputs = merge(
  include.root.inputs,
  {
    name               = "mgmt"
    environment        = "mgmt"
    vpc_cidr           = "10.0.0.0/16"
    availability_zones = ["us-east-1a", "us-east-1b", "us-east-1c"]
    enable_ipv6        = true
    enable_nat_gateway = true
    enable_flow_logs   = true
    flow_log_destination_arn = "arn:aws:s3:::aws-logs-${local.account_id}-${local.region}/vpc-flow-logs/mgmt/"
    flow_log_retention_days  = 365
    gateway_endpoints  = ["s3", "dynamodb"]
    interface_endpoints = [
      "ec2", "ecs", "logs", "monitoring", "ssm", "ssmmessages",
      "secretsmanager", "kms", "sts", "ecr.api", "ecr.dkr", "cloudformation",
      "organizations", "config", "securityhub", "guardduty"
    ]
    cluster_name = ""
    common_tags = {
      Environment = "mgmt"
      AccountName = "Management"
      Purpose     = "management-infrastructure"
    }
  }
)

# Dependências: logging bucket deve existir primeiro (para flow logs)
dependencies {
  paths = ["../logging"]
}