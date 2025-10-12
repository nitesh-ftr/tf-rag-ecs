output "cluster_id" {
  description = "ID of the created ECS cluster"
  value       = aws_ecs_cluster.main.id
}

output "cluster_name" {
  description = "Name of the created ECS cluster"
  value       = aws_ecs_cluster.main.name
}

output "alb_dns_name" {
  description = "DNS name of the Application Load Balancer"
  value       = aws_lb.rag_service.dns_name
}

output "rag_service_security_group_id" {
  description = "ID of the security group attached to the RAG service"
  value       = var.rag_service_sg_id
}

# output "ollama_service_security_group_id" {
#   description = "ID of the security group attached to the Ollama service"
#   value       = aws_security_group.ollama_service.id
# }

output "task_execution_role_arn" {
  description = "ARN of the ECS task execution role"
  value       = aws_iam_role.ecs_task_execution_role.arn
}

output "task_role_arn" {
  description = "ARN of the ECS task role"
  value       = aws_iam_role.ecs_task_role.arn
}


output "testing" {
  sensitive = true
  value = concat([
        { name = "PG_USER", valueFrom = "${var.rds_credentials_secret_arn}::username" },
        { name = "PG_PASSWORD", valueFrom = "${var.rds_credentials_secret_arn}::password" },
        { name = "PG_DB", valueFrom = "${var.rds_credentials_secret_arn}::dbname" },
        { name = "PG_HOST", valueFrom = "${var.rds_credentials_secret_arn}::host" },
        { name = "PG_PORT", valueFrom = "${var.rds_credentials_secret_arn}::port" }
      ], [for key, value in var.environment_variables : { name = upper(key), value = aws_ssm_parameter.environment_variables[key].value } if value != ""])
}