# SSM Params
resource "aws_ssm_parameter" "environment_variables" {
  for_each    = { for key, value in var.environment_variables : key => value if value != "" }
  name        = "/${var.project_name}/ssm/${each.key}"
  type        = "String"
  value       = each.value
  description = "${each.key} environment variable"
}

resource "aws_ssm_parameter" "supabase_anon_key" {
  name        = "/${var.project_name}/ssm/supabase_anon_key"
  type        = "SecureString"
  value       = var.supabase_anon_key
  description = "supabase_anon_key secret variable"
}

resource "aws_ssm_parameter" "supabase_service_role_key" {
  name        = "/${var.project_name}/ssm/supabase_service_role_key"
  type        = "SecureString"
  value       = var.supabase_service_role_key
  description = "supabase_service_role_key secret variable"
}


resource "aws_ssm_parameter" "openai_api_key" {
  name        = "/${var.project_name}/ssm/openai_api_key"
  type        = "SecureString"
  value       = var.openai_api_key
  description = "openai_api_key secret variable"
}

resource "aws_ssm_parameter" "aws_bedrock_api_key" {
  name        = "/${var.project_name}/ssm/aws_bedrock_api_key"
  type        = "SecureString"
  value       = var.aws_bedrock_api_key
  description = "aws_bedrock_api_key secret variable"
}

resource "aws_ssm_parameter" "anthropic_api_key" {
  name        = "/${var.project_name}/ssm/anthropic_api_key"
  type        = "SecureString"
  value       = var.anthropic_api_key
  description = "anthropic_api_key secret variable"
}

# Security Group Rules

resource "aws_vpc_security_group_egress_rule" "alb_egress_all" {
  security_group_id = var.alb_sg_id

  cidr_ipv4 = "0.0.0.0/0"
  #   from_port   = 0
  ip_protocol = "-1"
  #   to_port     = 0
}

resource "aws_vpc_security_group_ingress_rule" "alb_ingress_all" {
  security_group_id = var.alb_sg_id

  cidr_ipv4   = "0.0.0.0/0"
  from_port   = 80
  ip_protocol = "tcp"
  to_port     = 80
}

resource "aws_vpc_security_group_ingress_rule" "alb_ingress_all_https" {
  security_group_id = var.alb_sg_id

  cidr_ipv4   = "0.0.0.0/0"
  from_port   = 443
  ip_protocol = "tcp"
  to_port     = 443
}

resource "aws_vpc_security_group_egress_rule" "rag_egress_all" {
  security_group_id = var.rag_service_sg_id

  cidr_ipv4 = "0.0.0.0/0"
  #   from_port                    = 0
  ip_protocol = "-1"
  #   to_port                      = 0
}

resource "aws_vpc_security_group_ingress_rule" "alb_ingress_8080" {
  security_group_id = var.rag_service_sg_id

  referenced_security_group_id = var.alb_sg_id
  from_port                    = 8080
  ip_protocol                  = "tcp"
  to_port                      = 8080
}



# Create ECS Cluster
resource "aws_ecs_cluster" "main" {
  name = "${var.project_name}-cluster"

  setting {
    name  = "containerInsights"
    value = "enabled"
  }

  tags = var.tags
}

# Create ALB
resource "aws_lb" "rag_service" {
  name               = "${var.project_name}-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [var.alb_sg_id]
  subnets            = var.public_subnet_ids

  tags = var.tags
}

# ALB Target Group for RAG Service
resource "aws_lb_target_group" "rag_service" {
  name        = "${var.project_name}-rag-tg-v1"
  port        = 8080
  protocol    = "HTTP"
  vpc_id      = var.vpc_id
  target_type = "ip"

  health_check {
    enabled             = true
    healthy_threshold   = 2
    interval            = 30
    matcher             = "200"
    path                = "/healthz"
    port                = "traffic-port"
    timeout             = 5
    unhealthy_threshold = 3
  }

  lifecycle {
    create_before_destroy = true
  }

  tags = var.tags
}

# ALB Listener
resource "aws_lb_listener" "rag_service" {
  load_balancer_arn = aws_lb.rag_service.arn
  port              = "80"
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.rag_service.arn
  }
}

# Task Definition for RAG Service
resource "aws_ecs_task_definition" "rag_service" {
  family                   = "${var.project_name}-rag-service"
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = 1024
  memory                   = 2048
  execution_role_arn       = aws_iam_role.ecs_task_execution_role.arn
  task_role_arn            = aws_iam_role.ecs_task_role.arn

  container_definitions = jsonencode([
    {
      name      = "rag-service"
      image     = var.rag_service_image
      essential = true
      portMappings = [
        {
          containerPort = 8080
          protocol      = "tcp"
        }
      ]
      environment = [for key, value in var.environment_variables : { name = upper(key), value = aws_ssm_parameter.environment_variables[key].value } if value != ""]
      secrets = [
        { name = "SUPABASE_ANON_KEY", valueFrom = aws_ssm_parameter.supabase_anon_key.arn },
        { name = "SUPABASE_SERVICE_ROLE_KEY", valueFrom = aws_ssm_parameter.supabase_service_role_key.arn },
        { name = "OPENAI_API_KEY", valueFrom = aws_ssm_parameter.openai_api_key.arn },
        { name = "AWS_BEDROCK_API_KEY", valueFrom = aws_ssm_parameter.aws_bedrock_api_key.arn },
        { name = "ANTHROPIC_API_KEY", valueFrom = aws_ssm_parameter.anthropic_api_key.arn },
        { name = "PG_USER", valueFrom = "${var.rds_credentials_secret_arn}:username::" },
        { name = "PG_PASSWORD", valueFrom = "${var.rds_credentials_secret_arn}:password::" },
        { name = "PG_DB", valueFrom = "${var.rds_credentials_secret_arn}:dbname::" },
        { name = "PG_HOST", valueFrom = "${var.rds_credentials_secret_arn}:host::" },
        { name = "PG_PORT", valueFrom = "${var.rds_credentials_secret_arn}:port::" }
      ]

      logConfiguration = {
        logDriver = "awslogs"
        options = {
          awslogs-group         = aws_cloudwatch_log_group.ecs_rag_service_logs_group.name
          awslogs-region        = var.aws_region
          awslogs-stream-prefix = "ecs"
        }
      }
    }
  ])

  tags = var.tags
}

# ECS Service for RAG Service
resource "aws_ecs_service" "rag_service" {
  name            = "${var.project_name}-rag-service"
  cluster         = aws_ecs_cluster.main.id
  task_definition = aws_ecs_task_definition.rag_service.arn
  desired_count   = var.rag_service_desired_count
  launch_type     = "FARGATE"

  network_configuration {
    subnets          = var.private_subnet_ids
    security_groups  = [var.rag_service_sg_id]
    assign_public_ip = false
  }

  load_balancer {
    target_group_arn = aws_lb_target_group.rag_service.arn
    container_name   = "rag-service"
    container_port   = 8080
  }

  depends_on = [aws_lb_listener.rag_service]

  tags = var.tags
}

# IAM Roles
resource "aws_iam_role" "ecs_task_execution_role" {
  name = "${var.project_name}-ecs-task-execution-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ecs-tasks.amazonaws.com"
        }
      }
    ]
  })

  tags = var.tags
}

resource "aws_iam_role_policy_attachment" "ecs_task_execution_role_policy" {
  role       = aws_iam_role.ecs_task_execution_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

# Add SSM Parameter Store access
resource "aws_iam_role_policy" "ecs_task_execution_role_ssm" {
  name = "${var.project_name}-ecs-task-execution-ssm-policy"
  role = aws_iam_role.ecs_task_execution_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "ssm:GetParameters",
          "secretsmanager:GetSecretValue"
        ]
        Resource = concat(
          [
            aws_ssm_parameter.supabase_anon_key.arn,
            aws_ssm_parameter.supabase_service_role_key.arn,
            aws_ssm_parameter.openai_api_key.arn,
            aws_ssm_parameter.aws_bedrock_api_key.arn,
            aws_ssm_parameter.anthropic_api_key.arn,
            var.rds_credentials_secret_arn
          ],
          [
            for key, value in var.environment_variables : aws_ssm_parameter.environment_variables[key].arn if value != ""
        ])
      }
    ]
  })
}

resource "aws_iam_role" "ecs_task_role" {
  name = "${var.project_name}-ecs-task-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ecs-tasks.amazonaws.com"
        }
      }
    ]
  })

  tags = var.tags
}

resource "aws_iam_role_policy" "ecs_task_execution_role_ecr" {
  name = "${var.project_name}-ecs-task-execution-ecr-policy"
  role = aws_iam_role.ecs_task_execution_role.id

  policy = jsonencode({
    Version = "2012-10-17",
    Statement = [
      {
        Effect = "Allow",
        Action = [
          "ecr:GetAuthorizationToken",
          "ecr:BatchGetImage",
          "ecr:GetDownloadUrlForLayer"
        ],
        #         Resource = "arn:aws:ecr:us-east-1:881490106955:repository/tf-rag-ecs"
        Resource = "*"
      }
    ]
  })
}

resource "aws_iam_role_policy" "ecs_task_execution_role_logging" {
  name = "${var.project_name}-ecs-task-execution-logging-policy"
  role = aws_iam_role.ecs_task_execution_role.id

  policy = jsonencode({
    Version = "2012-10-17",
    Statement = [
      {
        Effect = "Allow",
        Action = [
          "logs:CreateLogStream",
          "logs:PutLogEvents",
          "logs:CreateLogGroup"
        ],
        Resource = "arn:aws:logs:*:*:*"
      }
    ]
  })
}

resource "aws_iam_role_policy" "ecs_task_execution_role_bedrock" {
  name = "${var.project_name}-ecs-task-execution-bedrock-policy"
  role = aws_iam_role.ecs_task_role.id

  policy = jsonencode({
    Version = "2012-10-17",
    Statement = [
      {
        Effect = "Allow",
        Action = [
          "bedrock:InvokeModel",
          "bedrock:InvokeModelWithResponseStream",
          "bedrock:ListFoundationModels",
          "bedrock:GetFoundationModel"
        ],
        Resource = "*"
      }
    ]
  })
}

resource "aws_cloudwatch_log_group" "ecs_rag_service_logs_group" {
  name = "ecs/${var.project_name}/rag-service"
}