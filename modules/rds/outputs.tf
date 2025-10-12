output "db_instance_endpoint" {
  description = "The connection endpoint for the RDS instance"
  value       = replace(aws_db_instance.main.endpoint,":${var.db_port}" ,"" )
}

output "db_instance_id" {
  description = "The RDS instance ID"
  value       = aws_db_instance.main.id
}

output "db_secret_arn" {
  description = "The ARN of the secret containing database credentials"
  value       = aws_secretsmanager_secret.rds_credentials.arn
}

output "db_security_group_id" {
  description = "The ID of the security group protecting the RDS instance"
  value       = var.rds_sg_id
}

output "bastion_instance_id" {
  description = "The ID of the bastion instance"
  value = aws_db_instance.main.id
}

output "ssm_command" {
  description = "Command to connect to the RDS instance using SSM; use localhost:5432 to access the rds locally"
  value = <<EOF
  aws ssm start-session
  --region ${var.region} \
  --target ${aws_db_instance.main.id} \
  --document-name AWS-StartPortForwardingSessionToRemoteHost \
  --parameters "host=${replace(aws_db_instance.main.endpoint,":${var.db_port}" ,"" )},portNumber=${var.db_port},localPortNumber=5432"
EOF
}