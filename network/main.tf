module "vpc" {
  source = "terraform-aws-modules/vpc/aws"
  version = "~> 5.0"

  name = var.vpc_name
  cidr = var.vpc_cidr

  azs             = var.availability_zones
  public_subnets  = var.public_subnet_cidrs
  private_subnets = var.private_subnet_cidrs
  database_subnets = var.database_subnet_cidrs

  # Enable NAT Gateway
  enable_nat_gateway = true
  single_nat_gateway = true  # Use only one NAT Gateway
  one_nat_gateway_per_az = false

  # DNS settings
  enable_dns_hostnames = true
  enable_dns_support   = true

  # Public subnet settings
  public_subnet_tags = {
    Type = "Public"
  }

  # Private subnet settings
  private_subnet_tags = {
    "kubernetes.io/role/internal-elb" = "1"
    Type = "Private"
  }

  # Database subnet settings
  database_subnet_tags = {
    Type = "Database"
  }

  tags = var.tags
}