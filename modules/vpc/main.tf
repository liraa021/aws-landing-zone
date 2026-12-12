# VPC Module — 3-tier Architecture with Transit Gateway & VPC Endpoints
# Supports multi-AZ, Flow Logs, DNS, IPv6, TGW attachments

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
  }
}

# ============================================================
# VPC Principal
# ============================================================
resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  ipv6_cidr_block      = var.enable_ipv6 ? "amazon" : null
  enable_dns_hostnames = true
  enable_dns_support   = true
  instance_tenancy     = "default"

  tags = merge(var.common_tags, {
    Name        = "${var.environment}-${var.name}-vpc"
    "kubernetes.io/role/elb" = "1"
  })
}

# ============================================================
# Subnets — 3 tiers x Multi-AZ
# ============================================================
resource "aws_subnet" "public" {
  count                   = length(var.availability_zones)
  vpc_id                  = aws_vpc.main.id
  cidr_block              = cidrsubnet(var.vpc_cidr, 4, count.index)
  ipv6_cidr_block         = var.enable_ipv6 ? cidrsubnet(aws_vpc.main.ipv6_cidr_block, 4, count.index) : null
  availability_zone       = var.availability_zones[count.index]
  map_public_ip_on_launch = true
  assign_ipv6_address_on_creation = var.enable_ipv6

  tags = merge(var.common_tags, {
    Name                                    = "${var.environment}-${var.name}-public-${var.availability_zones[count.index]}"
    "kubernetes.io/role/elb"                = "1"
    "kubernetes.io/cluster/${var.cluster_name}" = "shared"
    "network-tier"                          = "public"
  })
}

resource "aws_subnet" "private" {
  count             = length(var.availability_zones)
  vpc_id            = aws_vpc.main.id
  cidr_block        = cidrsubnet(var.vpc_cidr, 4, count.index + length(var.availability_zones))
  ipv6_cidr_block   = var.enable_ipv6 ? cidrsubnet(aws_vpc.main.ipv6_cidr_block, 4, count.index + length(var.availability_zones)) : null
  availability_zone = var.availability_zones[count.index]

  tags = merge(var.common_tags, {
    Name                                    = "${var.environment}-${var.name}-private-${var.availability_zones[count.index]}"
    "kubernetes.io/role/internal-elb"       = "1"
    "kubernetes.io/cluster/${var.cluster_name}" = "shared"
    "network-tier"                          = "private"
  })
}

resource "aws_subnet" "data" {
  count             = length(var.availability_zones)
  vpc_id            = aws_vpc.main.id
  cidr_block        = cidrsubnet(var.vpc_cidr, 4, count.index + 2 * length(var.availability_zones))
  ipv6_cidr_block   = var.enable_ipv6 ? cidrsubnet(aws_vpc.main.ipv6_cidr_block, 4, count.index + 2 * length(var.availability_zones)) : null
  availability_zone = var.availability_zones[count.index]

  tags = merge(var.common_tags, {
    Name                                    = "${var.environment}-${var.name}-data-${var.availability_zones[count.index]}"
    "network-tier"                          = "data"
  })
}

# ============================================================
# Internet Gateway & NAT Gateways
# ============================================================
resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id
  tags   = merge(var.common_tags, { Name = "${var.environment}-${var.name}-igw" })
}

resource "aws_eip" "nat" {
  count  = var.enable_nat_gateway ? length(var.availability_zones) : 0
  domain = "vpc"
  tags   = merge(var.common_tags, { Name = "${var.environment}-${var.name}-nat-eip-${count.index}" })
}

resource "aws_nat_gateway" "main" {
  count         = var.enable_nat_gateway ? length(var.availability_zones) : 0
  allocation_id = aws_eip.nat[count.index].id
  subnet_id     = aws_subnet.public[count.index].id
  connectivity_type = "public"
  tags          = merge(var.common_tags, { Name = "${var.environment}-${var.name}-nat-${var.availability_zones[count.index]}" })
  depends_on    = [aws_internet_gateway.main]
}

# ============================================================
# Route Tables
# ============================================================
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.main.id
  }
  route {
    ipv6_cidr_block = "::/0"
    gateway_id      = aws_internet_gateway.main.id
  }
  tags = merge(var.common_tags, { Name = "${var.environment}-${var.name}-public-rt" })
}

resource "aws_route_table" "private" {
  count  = var.enable_nat_gateway ? length(var.availability_zones) : 0
  vpc_id = aws_vpc.main.id
  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.main[count.index].id
  }
  tags = merge(var.common_tags, { Name = "${var.environment}-${var.name}-private-rt-${var.availability_zones[count.index]}" })
}

resource "aws_route_table_association" "public" {
  count          = length(var.availability_zones)
  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}

resource "aws_route_table_association" "private" {
  count          = var.enable_nat_gateway ? length(var.availability_zones) : 0
  subnet_id      = aws_subnet.private[count.index].id
  route_table_id = aws_route_table.private[count.index].id
}

# ============================================================
# VPC Endpoints (Gateway + Interface)
# ============================================================
resource "aws_vpc_endpoint" "gateway" {
  for_each = toset(var.gateway_endpoints)
  vpc_id            = aws_vpc.main.id
  service_name      = "com.amazonaws.${data.aws_region.current.name}.${each.key}"
  vpc_endpoint_type = "Gateway"
  route_table_ids   = [aws_route_table.public.id] + aws_route_table.private[*].id
  tags              = merge(var.common_tags, { Name = "${var.environment}-${var.name}-vpce-${each.key}" })
}

resource "aws_vpc_endpoint" "interface" {
  for_each = toset(var.interface_endpoints)
  vpc_id              = aws_vpc.main.id
  service_name        = "com.amazonaws.${data.aws_region.current.name}.${each.key}"
  vpc_endpoint_type   = "Interface"
  subnet_ids          = aws_subnet.private[*].id
  security_group_ids  = [aws_security_group.vpce.id]
  private_dns_enabled = true
  tags                = merge(var.common_tags, { Name = "${var.environment}-${var.name}-vpce-${each.key}" })
}

resource "aws_security_group" "vpce" {
  name        = "${var.environment}-${var.name}-vpce-sg"
  description = "Security Group for VPC Interface Endpoints"
  vpc_id      = aws_vpc.main.id

  ingress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = [var.vpc_cidr]
    description = "HTTPS from VPC CIDR"
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(var.common_tags, { Name = "${var.environment}-${var.name}-vpce-sg" })
}

# ============================================================
# Transit Gateway Attachment (se habilitado)
# ============================================================
resource "aws_ec2_transit_gateway_vpc_attachment" "tgw" {
  count           = var.transit_gateway_id != "" ? 1 : 0
  transit_gateway_id = var.transit_gateway_id
  vpc_id          = aws_vpc.main.id
  subnet_ids      = aws_subnet.private[*].id
  tags            = merge(var.common_tags, { Name = "${var.environment}-${var.name}-tgw-attach" })
}

# ============================================================
# VPC Flow Logs → CloudWatch / S3
# ============================================================
resource "aws_flow_log" "main" {
  count         = var.enable_flow_logs ? 1 : 0
  iam_role_arn  = var.flow_log_role_arn != "" ? var.flow_log_role_arn : aws_iam_role.flow_log.arn
  log_destination = var.flow_log_destination_arn != "" ? var.flow_log_destination_arn : aws_cloudwatch_log_group.flow_log.arn
  log_destination_type = var.flow_log_destination_arn != "" ? "s3" : "cloud-watch-logs"
  traffic_type  = "ALL"
  vpc_id        = aws_vpc.main.id
  max_aggregation_interval = 600
  tags          = merge(var.common_tags, { Name = "${var.environment}-${var.name}-flow-logs" })
}

resource "aws_iam_role" "flow_log" {
  count = var.enable_flow_logs && var.flow_log_role_arn == "" ? 1 : 0
  name = "${var.environment}-${var.name}-flow-log-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = { Service = "vpc-flow-logs.amazonaws.com" }
    }]
  })
}

resource "aws_iam_role_policy" "flow_log" {
  count = var.enable_flow_logs && var.flow_log_role_arn == "" ? 1 : 0
  role = aws_iam_role.flow_log[0].name
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = [
        "logs:CreateLogGroup",
        "logs:CreateLogStream",
        "logs:PutLogEvents",
        "logs:DescribeLogGroups",
        "logs:DescribeLogStreams"
      ]
      Effect   = "Allow"
      Resource = "*"
    }]
  })
}

resource "aws_cloudwatch_log_group" "flow_log" {
  count = var.enable_flow_logs && var.flow_log_destination_arn == "" ? 1 : 0
  name              = "/aws/vpc/flowlogs/${var.environment}-${var.name}"
  retention_in_days = var.flow_log_retention_days
  kms_key_id        = var.flow_log_kms_key_arn
  tags              = var.common_tags
}

# ============================================================
# DHCP Options (custom domain if needed)
# ============================================================
resource "aws_vpc_dhcp_options" "main" {
  count = var.dhcp_options_domain_name != "" ? 1 : 0
  domain_name = var.dhcp_options_domain_name
  domain_name_servers = var.dhcp_options_domain_name_servers
  tags = var.common_tags
}

resource "aws_vpc_dhcp_options_association" "main" {
  count = var.dhcp_options_domain_name != "" ? 1 : 0
  vpc_id = aws_vpc.main.id
  dhcp_options_id = aws_vpc_dhcp_options.main[0].id
}

# ============================================================
# Data Sources
# ============================================================
data "aws_region" "current" {}