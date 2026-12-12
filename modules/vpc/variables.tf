# VPC Module Variables

variable "name" {
  description = "Nome base para recursos (ex: 'prod', 'shared', 'workload')"
  type        = string
}

variable "environment" {
  description = "Ambiente (prod, staging, dev, sandbox, mgmt, log-archive, audit, network, shared)"
  type        = string
  validation {
    condition     = contains(["prod", "staging", "dev", "sandbox", "mgmt", "log-archive", "audit", "network", "shared"], var.environment)
    error_message = "Environment deve ser um dos: prod, staging, dev, sandbox, mgmt, log-archive, audit, network, shared"
  }
}

variable "vpc_cidr" {
  description = "CIDR block para a VPC (ex: 10.0.0.0/16)"
  type        = string
  validation {
    condition     = can(regex("^\\d{1,3}\\.\\d{1,3}\\.\\d{1,3}\\.\\d{1,3}/\\d{1,2}$", var.vpc_cidr))
    error_message = "Deve ser um CIDR válido (ex: 10.0.0.0/16)"
  }
}

variable "availability_zones" {
  description = "Lista de AZs para subnets (mínimo 2, recomendado 3)"
  type        = list(string)
  validation {
    condition     = length(var.availability_zones) >= 2
    error_message = "Mínimo 2 AZs para alta disponibilidade"
  }
}

variable "enable_ipv6" {
  description = "Habilitar IPv6 na VPC e subnets"
  type        = bool
  default     = true
}

variable "enable_nat_gateway" {
  description = "Criar NAT Gateways (um por AZ) para subnets privadas"
  type        = bool
  default     = true
}

variable "enable_flow_logs" {
  description = "Habilitar VPC Flow Logs"
  type        = bool
  default     = true
}

variable "flow_log_role_arn" {
  description = "ARN de role IAM existente para Flow Logs (se não informado, cria nova)"
  type        = string
  default     = ""
}

variable "flow_log_destination_arn" {
  description = "ARN de destino (S3 bucket ou CloudWatch Log Group) para Flow Logs"
  type        = string
  default     = ""
}

variable "flow_log_retention_days" {
  description = "Retenção em dias para CloudWatch Log Group (se criado)"
  type        = number
  default     = 90
}

variable "flow_log_kms_key_arn" {
  description = "ARN de KMS Key para criptografar Flow Logs"
  type        = string
  default     = ""
}

variable "transit_gateway_id" {
  description = "ID do Transit Gateway para attachment (vazio = não cria)"
  type        = string
  default     = ""
}

variable "gateway_endpoints" {
  description = "Lista de Gateway Endpoints (S3, DynamoDB)"
  type        = list(string)
  default     = ["s3", "dynamodb"]
}

variable "interface_endpoints" {
  description = "Lista de Interface Endpoints (ex: ec2, ecs, logs, monitoring, ssm, secretsmanager, kms, sts, ecr.api, ecr.dkr, cloudformation)"
  type        = list(string)
  default     = [
    "ec2", "ecs", "logs", "monitoring", "ssm", "ssmmessages",
    "secretsmanager", "kms", "sts", "ecr.api", "ecr.dkr", "cloudformation"
  ]
}

variable "dhcp_options_domain_name" {
  description = "Domain name para DHCP Options Set (ex: corp.example.com)"
  type        = string
  default     = ""
}

variable "dhcp_options_domain_name_servers" {
  description = "DNS servers para DHCP Options (ex: ['10.0.0.2', 'AmazonProvidedDNS'])"
  type        = list(string)
  default     = ["AmazonProvidedDNS"]
}

variable "cluster_name" {
  description = "Nome do cluster EKS (para tags kubernetes.io/cluster/*)"
  type        = string
  default     = ""
}

variable "common_tags" {
  description = "Tags comuns aplicadas a todos os recursos"
  type        = map(string)
  default     = {}
}