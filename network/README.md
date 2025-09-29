# AWS VPC Network Module

This Terraform module creates a Virtual Private Cloud (VPC) in AWS with a structured network layout including public, private, and database subnets. The module utilizes the official AWS VPC module from the Terraform Registry.

## Features

- Creates a VPC with customizable CIDR block
- Sets up public, private, and database subnets across multiple availability zones
- Configures NAT Gateway for private subnet internet access
- Enables DNS hostnames and DNS support
- Applies appropriate tags for subnet identification
- Kubernetes-ready with proper tags for internal load balancers

## Requirements

- Terraform >= 1.0
- AWS Provider
- Access to AWS with appropriate permissions to create VPC resources

## Usage

```hcl
module "network" {
  source = "./network"

  vpc_name           = "my-vpc"
  vpc_cidr          = "10.0.0.0/16"
  availability_zones = ["us-east-1a", "us-east-1b"]
  
  public_subnet_cidrs   = ["10.0.1.0/24", "10.0.2.0/24"]
  private_subnet_cidrs  = ["10.0.10.0/24"]
  database_subnet_cidrs = ["10.0.20.0/24"]
  
  tags = {
    Environment = "production"
    Project     = "my-project"
  }
}
```

## Input Variables

| Name | Description | Type | Default |
|------|-------------|------|---------|
| region | AWS region | string | "us-east-1" |
| vpc_name | Name of the VPC | string | - |
| vpc_cidr | CIDR block for VPC | string | "10.0.0.0/16" |
| availability_zones | List of availability zones | list(string) | - |
| public_subnet_cidrs | CIDR blocks for public subnets | list(string) | ["10.0.1.0/24", "10.0.2.0/24"] |
| private_subnet_cidrs | CIDR block for private subnet | list(string) | ["10.0.10.0/24"] |
| database_subnet_cidrs | CIDR block for database subnet | list(string) | ["10.0.20.0/24"] |
| tags | Tags to apply to resources | map(string) | {} |

## Outputs

| Name | Description |
|------|-------------|
| vpc_id | The ID of the VPC |
| public_subnet_ids | List of IDs of public subnets |
| private_subnet_ids | List of IDs of private subnets |
| database_subnet_ids | List of IDs of database subnets |
| nat_public_ips | List of public Elastic IPs created for NAT Gateway |

## Network Architecture

The VPC is configured with the following components:

1. **Public Subnets**: 
   - Direct internet access through Internet Gateway
   - Suitable for public-facing resources (load balancers, bastion hosts)
   - Tagged with `Type = "Public"`

2. **Private Subnets**:
   - Internet access through NAT Gateway
   - Suitable for application servers and internal resources
   - Tagged with `Type = "Private"` and Kubernetes internal load balancer tags

3. **Database Subnets**:
   - Isolated subnet for database resources
   - No direct internet access
   - Tagged with `Type = "Database"`

4. **NAT Gateway**:
   - Single NAT Gateway for cost optimization
   - Provides internet access for private subnets

## Notes

- The module uses a single NAT Gateway to optimize costs
- DNS hostnames and DNS support are enabled by default
- Subnet tags are configured for compatibility with Kubernetes load balancers
- The module uses the latest version (~> 5.0) of the AWS VPC module