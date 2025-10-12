variable "project_name" {
  description = "Name of the project, used as prefix for all resources"
  type        = string
}

variable "aws_region" {
  description = "AWS region where resources will be created"
  type        = string
}

variable "vpc_id" {
  description = "ID of the VPC where resources will be created"
  type        = string
}

variable "private_subnet_ids" {
  description = "List of private subnet IDs where ECS tasks will run"
  type        = list(string)
}

variable "public_subnet_ids" {
  description = "List of public subnet IDs where ALB will be created"
  type        = list(string)
}

variable "rag_service_image" {
  description = "Docker image for the RAG service"
  type        = string
}

variable "ollama_service_image" {
  description = "Docker image for the Ollama service"
  type        = string
}

variable "rag_service_desired_count" {
  description = "Desired number of RAG service tasks"
  type        = number
  default     = 2
}

variable "rds_credentials_secret_arn" {
  description = "ARN of the Secrets Manager secret storing RDS credentials"
  type        = string
}

variable "tags" {
  description = "Tags to be applied to all resources"
  type        = map(string)
  default     = {}
}

## Application variables

variable "environment_variables" {
  type = map(string)
  default = {
    "supabase_url"            = "dummy",
    "ai_provider"             = "openai",
    "openai_embed_model"      = "rjmalagon/gte-qwen2-1.5b-instruct-embed-f16",
    "openai_chat_model"       = "llama3.2",
    "aws_bedrock_base_url"    = "https://bedrock-runtime.us-east-1.amazonaws.com/openai/v1"
    "aws_bedrock_embed_model" = "amazon.titan-embed-text-v1",
    "aws_bedrock_chat_model"  = "us.meta.llama3-2-3b-instruct-v1:0",
    "anthropic_chat_model"    = "claude-3-5-sonnet-20241022",
    "environment"             = "development"
    "log_level"               = "INFO"
  }
}

variable "supabase_anon_key" {
  sensitive = true
}
variable "supabase_service_role_key" {
  sensitive = true
}
variable "openai_api_key" {
  sensitive = true
}
variable "aws_bedrock_api_key" {
  sensitive = true
  default = ""
}
variable "anthropic_api_key" {
  sensitive = true
}

variable "rag_service_sg_id" {}
variable "alb_sg_id" {}