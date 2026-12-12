package test

import (
	"testing"

	"github.com/gruntwork-io/terratest/modules/aws"
	"github.com/gruntwork-io/terratest/modules/terraform"
	"github.com/stretchr/testify/assert"
)

func TestVPCModule(t *testing.T) {
	t.Parallel()

	awsRegion := "us-east-1"
	accountID := aws.GetAccountID(t, awsRegion)

	terraformOptions := &terraform.Options{
		TerraformDir: "../modules/vpc",
		Vars: map[string]interface{}{
			"name":               "test",
			"environment":        "sandbox",
			"vpc_cidr":           "10.200.0.0/16",
			"availability_zones": []string{"us-east-1a", "us-east-1b", "us-east-1c"},
			"enable_ipv6":        true,
			"enable_nat_gateway": true,
			"enable_flow_logs":   false,
			"gateway_endpoints":  []string{"s3", "dynamodb"},
			"interface_endpoints": []string{
				"ec2", "ecs", "logs", "monitoring", "ssm", "ssmmessages",
				"secretsmanager", "kms", "sts", "ecr.api", "ecr.dkr", "cloudformation",
			},
			"common_tags": map[string]string{
				"Environment": "test",
				"ManagedBy":   "terratest",
			},
		},
		EnvVars: map[string]string{
			"AWS_DEFAULT_REGION": awsRegion,
		},
	}

	defer terraform.Destroy(t, terraformOptions)

	terraform.InitAndApply(t, terraformOptions)

	vpcID := terraform.Output(t, terraformOptions, "vpc_id")
	assert.NotEmpty(t, vpcID)

	publicSubnets := terraform.OutputList(t, terraformOptions, "public_subnet_ids")
	assert.Len(t, publicSubnets, 3)

	privateSubnets := terraform.OutputList(t, terraformOptions, "private_subnet_ids")
	assert.Len(t, privateSubnets, 3)

	dataSubnets := terraform.OutputList(t, terraformOptions, "data_subnet_ids")
	assert.Len(t, dataSubnets, 3)

	natGateways := terraform.OutputList(t, terraformOptions, "nat_gateway_ids")
	assert.Len(t, natGateways, 3)

	igwID := terraform.Output(t, terraformOptions, "internet_gateway_id")
	assert.NotEmpty(t, igwID)

	// Verificar se VPC existe na AWS
	vpc := aws.GetVpcById(t, awsRegion, vpcID)
	assert.Equal(t, "10.200.0.0/16", vpc.CidrBlock)
	assert.True(t, *vpc.EnableDnsHostnames)
	assert.True(t, *vpc.EnableDnsSupport)

	// Verificar subnets públicas têm map_public_ip_on_launch
	for _, subnetID := range publicSubnets {
		subnet := aws.GetSubnetById(t, awsRegion, subnetID)
		assert.True(t, *subnet.MapPublicIpOnLaunch)
		assert.Contains(t, []string{"us-east-1a", "us-east-1b", "us-east-1c"}, *subnet.AvailabilityZone)
	}

	// Verificar subnets privadas NÃO têm map_public_ip_on_launch
	for _, subnetID := range privateSubnets {
		subnet := aws.GetSubnetById(t, awsRegion, subnetID)
		assert.False(t, *subnet.MapPublicIpOnLaunch)
	}

	// Verificar NAT Gateways estão em subnets públicas
	for _, natID := range natGateways {
		nat := aws.GetNatGatewayById(t, awsRegion, natID)
		assert.Equal(t, "available", *nat.State)
		assert.Contains(t, publicSubnets, *nat.SubnetId)
	}

	// Verificar VPC Endpoints
	vpceIDs := terraform.OutputMap(t, terraformOptions, "gateway_vpc_endpoint_ids")
	assert.Contains(t, vpceIDs, "s3")
	assert.Contains(t, vpceIDs, "dynamodb")

	interfaceEndpoints := terraform.OutputMap(t, terraformOptions, "interface_vpc_endpoint_ids")
	expectedEndpoints := []string{"ec2", "ecs", "logs", "monitoring", "ssm", "ssmmessages", "secretsmanager", "kms", "sts", "ecr.api", "ecr.dkr", "cloudformation"}
	for _, ep := range expectedEndpoints {
		assert.Contains(t, interfaceEndpoints, ep, "Interface endpoint %s não encontrado", ep)
	}
}