variable "region" {
  type        = string
  description = "AWS region"
  default     = "us-east-1"
}
variable "environment" {
  type        = string
  description = "The name of the environment"
  default     = "dev"
}

variable "tags" {
  description = "Tags to be applied to all resources"
  type        = map(string)
  default     = {}
}

variable "environment_variables" {
  type = map(string)
}

variable "rag_service_image" {}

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
}
variable "anthropic_api_key" {
  sensitive = true
}

variable "db_port" {
  default = "5432"
}

