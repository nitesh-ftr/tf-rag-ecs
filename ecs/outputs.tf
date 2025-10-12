output "db_instance_endpoint" {
  description = "The connection endpoint for the RDS instance"
  value       = module.rds.db_instance_endpoint
}

output "db_instance_id" {
  description = "The RDS instance ID"
  value       = module.rds.db_instance_id
}

output "db_secret_arn" {
  description = "The ARN of the secret containing database credentials"
  value       = module.rds.db_secret_arn
}

output "db_security_group_id" {
  description = "The ID of the security group protecting the RDS instance"
  value       = module.rds.db_security_group_id
}

output "bastion_instance_id" {
  value = module.rds.bastion_instance_id
}

output "ssm_command" {
  value = module.rds.ssm_command
}

output "testing" {
  sensitive = true
  value = module.ecs.testing
}