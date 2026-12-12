# ADR 001: VPC Design — 3-Tier Architecture with Transit Gateway

**Status:** Accepted  
**Date:** 2024-12-12  
**Author:** Rodrigo Lira

## Contexto

Precisamos de uma arquitetura de rede AWS escalável, segura e que suporte:
- Múltiplas contas AWS (Organizations)
- Workloads Kubernetes (EKS) e VMs (EC2)
- Conectividade híbrida (VPN/Direct Connect)
- Isolamento de camadas (public, private, data)
- Observabilidade de tráfego (Flow Logs)

## Decisão

Adotar **VPC 3-tier por conta/workload** com **Transit Gateway (TGW)** para conectividade inter-VPC e híbrida.

### Estrutura de Subnets (por AZ)
| Tier | CIDR Offset | Uso | NAT | Route to Internet |
|------|-------------|-----|-----|-------------------|
| Public | +0 | ALB, NAT GW, Bastion | N/A | IGW |
| Private | +1 | EKS Workers, EC2 Apps, Lambda | Sim (1 NAT/AZ) | NAT GW |
| Data | +2 | RDS, ElastiCache, Redshift, FSx | Não | Nenhum (apenas TGW) |

### Transit Gateway
- **Hub-and-Spoke**: Network Account = Hub, Workload Accounts = Spokes
- **Route Tables separadas** por domínio (prod, staging, dev, shared, on-prem)
- **Appliance Mode** para Network Firewall / 3rd party appliances
- **Multicast** desabilitado (não necessário)

### VPC Endpoints
- **Gateway**: S3, DynamoDB (grátis, route table level)
- **Interface (PrivateLink)**: Todos os serviços AWS usados (EC2, ECS, Logs, Monitoring, SSM, SecretsManager, KMS, STS, ECR, CloudFormation, etc.)
- **Security Group dedicado** para endpoints (ingress 443 from VPC CIDR)

### IPv6
- Habilitado por padrão (`amazon` pool)
- Subnets recebem /64 via `cidrsubnet`
- Preparado para dual-stack ALB/NLB futuro

## Alternativas Consideradas

| Opção | Prós | Contras | Decisão |
|-------|------|---------|---------|
| Single VPC shared | Simples | Sem isolamento, blast radius grande | ❌ |
| VPC peering mesh | Baixo custo | Não escala (128 VPCs), sem TGW features | ❌ |
| **TGW Hub-Spoke** | Escala, centralizado, roteamento avançado | Custo TGW + data processing | ✅ |
| Cloud WAN | Gerenciado, global | Menos controle, preview em algumas regiões | ⏳ Futuro |

## Consequências

### Positivas
- Isolamento claro por tier e ambiente
- Escala para centenas de VPCs/Contas
- Conectividade híbrida nativa (VPN/DX attachments)
- Segurança: Data tier sem internet access
- Observabilidade: Flow Logs em todas as VPCs

### Negativas
- Custo: TGW (~$0.05/hr/attachment) + data processing
- Complexidade: Route tables, associations, propagations
- Latência: +1 hop inter-VPC via TGW

## Implementação

- Módulo Terraform: `modules/vpc/`
- Variáveis: `vpc_cidr`, `availability_zones`, `enable_nat_gateway`, `transit_gateway_id`
- Outputs: subnet IDs por tier, TGW attachment ID, VPCE IDs
- Testes: Terratest valida criação, CIDRs, NAT GWs, endpoints

## Referências

- [AWS Transit Gateway Workshop](https://catalog.workshops.aws/transit-gateway/en-US)
- [AWS Well-Architected: Network](https://docs.aws.amazon.com/wellarchitected/latest/framework/network.html)
- [CIDR Planning Guide](https://docs.aws.amazon.com/vpc/latest/userguide/VPC_Subnets.html)