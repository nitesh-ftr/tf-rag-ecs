# Create a random password for RDS
resource "random_password" "db_password" {
  length  = 16
  special = true
}

# Store the password in AWS Secrets Manager
resource "aws_secretsmanager_secret" "rds_credentials" {
  name = "rds/${var.project}/credentials"
  tags = var.tags
}

resource "aws_secretsmanager_secret_version" "rds_credentials" {
  secret_id = aws_secretsmanager_secret.rds_credentials.id
  secret_string = jsonencode({
    username = "postgres"
    password = random_password.db_password.result
    host     = replace(aws_db_instance.main.endpoint,":${var.db_port}" ,"" )
    port     = var.db_port
    dbname   = var.db_name
  })
}

# Create RDS subnet group
resource "aws_db_subnet_group" "main" {
  name       = "${var.project}-rds-subnet-group"
  subnet_ids = var.database_private_subnet_ids
  tags       = var.tags
}

# Create RDS parameter group for pgvector
# resource "aws_db_parameter_group" "main" {
#   family = "postgres17"
#   name   = "${var.project}-rds-pg"
#
#   parameter {
#     name  = "shared_preload_libraries"
#     value = "pg_stat_statements,pgvector"
#   }
#
#   tags = var.tags
# }

# Security Group Rules for RDS
# resource "aws_vpc_security_group_egress_rule" "alb_egress_all" {
#   security_group_id = var.rds_sg_id
#
#   cidr_ipv4   = "0.0.0.0/0"
#   from_port   = 0
#   ip_protocol = "-1"
#   to_port     = 0
# }

resource "aws_vpc_security_group_ingress_rule" "ingress_rds" {
  for_each = {for val in var.allowed_security_groups: val => val}
  security_group_id = var.rds_sg_id

  referenced_security_group_id = each.value
  from_port   = var.db_port
  ip_protocol = "tcp"
  to_port     = var.db_port
}

# Create RDS instance
resource "aws_db_instance" "main" {
  identifier = "${var.project}-postgres"

  engine         = "postgres"
  engine_version = "17"
  instance_class = var.db_instance_class

  allocated_storage     = 20
  storage_type         = "gp3"
  storage_encrypted    = true

  db_name  = var.db_name
  username = "postgres"
  password = random_password.db_password.result
  port     = var.db_port

  vpc_security_group_ids = [var.rds_sg_id]
  db_subnet_group_name   = aws_db_subnet_group.main.name
#   parameter_group_name   = aws_db_parameter_group.main.name

  multi_az               = false
  publicly_accessible    = false
  skip_final_snapshot   = true

  backup_retention_period = 7
  backup_window          = "03:00-04:00"
  maintenance_window     = "Mon:04:00-Mon:05:00"

  performance_insights_enabled = true
  monitoring_interval         = 60
  monitoring_role_arn        = aws_iam_role.rds_monitoring.arn

  tags = var.tags
}

# Create IAM role for RDS monitoring
resource "aws_iam_role" "rds_monitoring" {
  name = "${var.project}-rds-monitoring"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "monitoring.rds.amazonaws.com"
        }
      }
    ]
  })

  tags = var.tags
}

resource "aws_iam_role_policy_attachment" "rds_monitoring" {
  role       = aws_iam_role.rds_monitoring.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonRDSEnhancedMonitoringRole"
}

# Create an S3 bucket for database backups
resource "aws_s3_bucket" "db_backups" {
  bucket = "${var.project}-rds-backups-${data.aws_caller_identity.current.account_id}"
  
  tags = var.tags
}

resource "aws_s3_bucket_versioning" "db_backups" {
  bucket = aws_s3_bucket.db_backups.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "db_backups" {
  bucket = aws_s3_bucket.db_backups.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# Get current AWS account ID
data "aws_caller_identity" "current" {}

# Bastion EC2 for RDS developer access
resource "aws_launch_template" "bastion_lt" {
  name = "${var.project}-bastion-lt"
  metadata_options {
    http_tokens = "required"
  }

}

resource "aws_instance" "bastion_instance" {
  launch_template {
    id      = aws_launch_template.bastion_lt.id
    version = aws_launch_template.bastion_lt.latest_version
  }
  ami                  = var.ami
  instance_type        = var.ec2_instance_type
  iam_instance_profile = aws_iam_instance_profile.ec2_instance_profile.name
  subnet_id            = var.ec2_subnet_id
  vpc_security_group_ids = [var.bastion_instance_sg]
  tags                 = {
    Name = "${var.project}-bastion-instance"
  }
}

resource "aws_vpc_security_group_egress_rule" "egress_bastion_rule_1" {
  security_group_id = var.bastion_instance_sg

  cidr_ipv4   = var.vpc_cidr
  from_port   = 5432
  ip_protocol = "tcp"
  to_port     = 5432
  description = "allow outbound TCP 5432 to the VPC"
}

resource "aws_vpc_security_group_egress_rule" "egress_bastion_rule_2" {
  security_group_id = var.bastion_instance_sg

  cidr_ipv4   = var.vpc_cidr
  from_port   = 443
  ip_protocol = "tcp"
  to_port     = 443
  description = "allow outbound HTTPS to the VPC"
}

# resource "aws_security_group" "bastion_instance_sg" {
#  description = "SG for EC2 Instance"
#  vpc_id      = var.vpc_id
#  egress {
#    description = "allow outbound HTTPS to the VPC"
#    from_port   = 443
#    protocol    = "tcp"
#    to_port     = 443
#    cidr_blocks = [var.vpc_cidr]
#  }
#  egress {
#    description = "allow outbound HTTPS to the VPC"
#    from_port   = 5432
#    protocol    = "tcp"
#    to_port     = 5432
#    cidr_blocks = [var.vpc_cidr]
#  }
#  tags = {
#    Name = "${var.project}-bastion-ec2-sg"
#  }
# }

resource "aws_iam_instance_profile" "ec2_instance_profile" {
 path = "/"
 role = aws_iam_role.ec2_instance_role.name
}

resource "aws_iam_role" "ec2_instance_role" {
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      }
    ]
  })
 path                = "/"
 managed_policy_arns = ["arn:aws:iam::aws:policy/service-role/AmazonEC2RoleforSSM"]
 tags                = {
   Name = "${var.project}-bastion-role"
 }
}

# resource "aws_security_group" "endpoint_services_sg" {
#  description = "VPC Endpoints services Security Group"
#  vpc_id      = var.vpc_id
#  ingress {
#    description     = "allow outbound HTTPS from the EC2 instance"
#    from_port       = 443
#    protocol        = "tcp"
#    to_port         = 443
#    security_groups = [aws_security_group.bastion_instance_sg.id]
#    cidr_blocks     = [var.vpc_cidr]
#  }
#  egress {
#    description = "allow outbound HTTPS to the VPC"
#    from_port   = 443
#    protocol    = "tcp"
#    to_port     = 443
#    cidr_blocks = [var.vpc_cidr]
#  }
#  tags = {
#    Name = "${var.project}-vpc-endpoint-services-sg"
#  }
# }

resource "aws_vpc_security_group_egress_rule" "egress_to_vpc_for_endpoint_services" {
  security_group_id = var.endpoint_services_sg

  cidr_ipv4   = var.vpc_cidr
  from_port   = 443
  ip_protocol = "tcp"
  to_port     = 443
}

resource "aws_vpc_security_group_ingress_rule" "ingress_from_vpc_for_endpoint_services" {
  security_group_id = var.endpoint_services_sg

  cidr_ipv4   = var.vpc_cidr
  from_port   = 443
  ip_protocol = "tcp"
  to_port     = 443
}

resource "aws_vpc_security_group_ingress_rule" "ingress_from_bastion_for_endpoint_services" {
  security_group_id = var.endpoint_services_sg

  referenced_security_group_id = var.bastion_instance_sg
  from_port   = 443
  ip_protocol = "tcp"
  to_port     = 443
}



resource "aws_vpc_endpoint" "ssm_vpc_endpoint" {
 service_name        = "com.amazonaws.${var.region}.ssm"
 vpc_id              = var.vpc_id
 subnet_ids          = [var.ec2_subnet_id]
 security_group_ids  = [var.endpoint_services_sg]
 vpc_endpoint_type   = "Interface"
 private_dns_enabled = true
}

resource "aws_vpc_endpoint" "ssm_messages_vpc_endpoint" {
 service_name        = "com.amazonaws.${var.region}.ssmmessages"
 vpc_id              = var.vpc_id
 subnet_ids          = [var.ec2_subnet_id]
 security_group_ids  = [var.endpoint_services_sg]
 vpc_endpoint_type   = "Interface"
 private_dns_enabled = true
}

resource "aws_vpc_endpoint" "ec2_messages_vpc_endpoint" {
 service_name        = "com.amazonaws.${var.region}.ec2messages"
 vpc_id              = var.vpc_id
 subnet_ids          = [var.ec2_subnet_id]
 security_group_ids  = [var.endpoint_services_sg]
 vpc_endpoint_type   = "Interface"
 private_dns_enabled = true
}