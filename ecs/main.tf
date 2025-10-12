locals {
  project_name        = "${var.environment}-rag"
  vpc_id              = data.terraform_remote_state.network.outputs.vpc_id
  private_subnet_ids  = data.terraform_remote_state.network.outputs.private_subnet_ids
  public_subnet_ids   = data.terraform_remote_state.network.outputs.public_subnet_ids
  database_subnet_ids = data.terraform_remote_state.network.outputs.database_subnet_ids
  vpc_cidr_block      = data.terraform_remote_state.network.outputs.vpc_cidr
}

# Create security group for ALB
resource "aws_security_group" "alb" {
  name        = "${local.project_name}-alb-sg"
  description = "Security group for ALB"
  vpc_id      = local.vpc_id

  tags = var.tags
}


# Create security group for ECS Service
resource "aws_security_group" "rag_service" {
  name        = "${local.project_name}-rag-service-sg"
  description = "Security group for RAG service"
  vpc_id      = local.vpc_id

  tags = var.tags
}

# Create security group for RDS
resource "aws_security_group" "rds" {
  name_prefix = "${local.project_name}-rds-rag"
  vpc_id      = local.vpc_id

  tags = var.tags
}

resource "aws_security_group" "bastion_instance_sg" {
  description = "SG for EC2 Instance"
  vpc_id      = local.vpc_id

  tags = {
    Name = "${local.project_name}-bastion-ec2-sg"
  }
}

resource "aws_security_group" "endpoint_services_sg" {
  description = "VPC Endpoints services Security Group"
  vpc_id      = local.vpc_id

  tags = {
    Name = "${local.project_name}-vpc-endpoint-services-sg"
  }
}


module "ecs" {
  source                     = "./../modules/ecs"
  aws_region                 = var.region
  ollama_service_image       = ""
  private_subnet_ids         = local.private_subnet_ids
  project_name               = "dev-rag"
  public_subnet_ids          = local.public_subnet_ids
  rag_service_image          = var.rag_service_image
  rag_service_desired_count  = 1
  rds_credentials_secret_arn = module.rds.db_secret_arn
  vpc_id                     = local.vpc_id
  environment_variables      = var.environment_variables
  anthropic_api_key          = var.anthropic_api_key
  aws_bedrock_api_key        = var.aws_bedrock_api_key
  openai_api_key             = var.openai_api_key
  supabase_anon_key          = var.supabase_anon_key
  supabase_service_role_key  = var.supabase_service_role_key
  rag_service_sg_id          = aws_security_group.rag_service.id
  alb_sg_id                  = aws_security_group.alb.id
}

module "rds" {
  source                      = "./../modules/rds"
  database_private_subnet_ids = local.database_subnet_ids
  ec2_subnet_id               = local.private_subnet_ids[0]
  project                     = "dev-rag"
  region                      = var.region
  vpc_cidr                    = local.vpc_cidr_block
  vpc_id                      = local.vpc_id
  rds_sg_id                   = aws_security_group.rds.id
  allowed_security_groups     = [aws_security_group.rag_service.id, aws_security_group.bastion_instance_sg.id]
  bastion_instance_sg         = aws_security_group.bastion_instance_sg.id
  endpoint_services_sg        = aws_security_group.endpoint_services_sg.id
}