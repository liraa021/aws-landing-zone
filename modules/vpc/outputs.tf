# VPC Module Outputs

output "vpc_id" {
  description = "ID da VPC criada"
  value       = aws_vpc.main.id
}

output "vpc_cidr" {
  description = "CIDR block da VPC"
  value       = aws_vpc.main.cidr_block
}

output "vpc_ipv6_cidr_block" {
  description = "IPv6 CIDR block da VPC (se habilitado)"
  value       = aws_vpc.main.ipv6_cidr_block
}

output "public_subnet_ids" {
  description = "IDs das subnets públicas"
  value       = aws_subnet.public[*].id
}

output "private_subnet_ids" {
  description = "IDs das subnets privadas"
  value       = aws_subnet.private[*].id
}

output "data_subnet_ids" {
  description = "IDs das subnets de dados"
  value       = aws_subnet.data[*].id
}

output "public_subnet_cidrs" {
  description = "CIDRs das subnets públicas"
  value       = aws_subnet.public[*].cidr_block
}

output "private_subnet_cidrs" {
  description = "CIDRs das subnets privadas"
  value       = aws_subnet.private[*].cidr_block
}

output "data_subnet_cidrs" {
  description = "CIDRs das subnets de dados"
  value       = aws_subnet.data[*].cidr_block
}

output "availability_zones" {
  description = "AZs utilizadas"
  value       = var.availability_zones
}

output "internet_gateway_id" {
  description = "ID do Internet Gateway"
  value       = aws_internet_gateway.main.id
}

output "nat_gateway_ids" {
  description = "IDs dos NAT Gateways"
  value       = var.enable_nat_gateway ? aws_nat_gateway.main[*].id : []
}

output "nat_eip_ids" {
  description = "IDs dos Elastic IPs dos NAT Gateways"
  value       = var.enable_nat_gateway ? aws_eip.nat[*].id : []
}

output "public_route_table_id" {
  description = "ID da Route Table pública"
  value       = aws_route_table.public.id
}

output "private_route_table_ids" {
  description = "IDs das Route Tables privadas"
  value       = var.enable_nat_gateway ? aws_route_table.private[*].id : []
}

output "vpce_security_group_id" {
  description = "ID do Security Group dos VPC Endpoints"
  value       = aws_security_group.vpce.id
}

output "gateway_vpc_endpoint_ids" {
  description = "Mapa de Gateway VPC Endpoint IDs"
  value       = { for k, v in aws_vpc_endpoint.gateway : k => v.id }
}

output "interface_vpc_endpoint_ids" {
  description = "Mapa de Interface VPC Endpoint IDs"
  value       = { for k, v in aws_vpc_endpoint.interface : k => v.id }
}

output "transit_gateway_attachment_id" {
  description = "ID do Transit Gateway Attachment (se criado)"
  value       = var.transit_gateway_id != "" ? aws_ec2_transit_gateway_vpc_attachment.tgw[0].id : ""
}

output "flow_log_id" {
  description = "ID do VPC Flow Log"
  value       = var.enable_flow_logs ? aws_flow_log.main[0].id : ""
}

output "flow_log_cloudwatch_log_group_name" {
  description = "Nome do CloudWatch Log Group para Flow Logs"
  value       = var.enable_flow_logs && var.flow_log_destination_arn == "" ? aws_cloudwatch_log_group.flow_log[0].name : ""
}