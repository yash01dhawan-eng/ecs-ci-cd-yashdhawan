data "aws_vpc" "existing" {
  id = var.vpc_id
}

resource "aws_security_group" "alb" {
  name   = "sample-cicd-alb-sg"
  vpc_id = data.aws_vpc.existing.id

  ingress {
    description = "enable port for http traffic"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "traffic to ECS tasks"
    from_port   = 3000
    to_port     = 3000
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_lb" "main" {
  name               = "sample-cicd-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb.id]
  subnets            = var.public_subnet_ids
}

resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.main.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type = "forward"

    forward {
      target_group {
        arn    = module.blue.target_group_arn
        weight = 9
      }

      target_group {
        arn    = module.green.target_group_arn
        weight = 0
      }
    }
  }
}

resource "aws_lb_listener_rule" "green_header" {
  listener_arn = aws_lb_listener.http.arn
  priority     = 1

  action {
    type             = "forward"
    target_group_arn = module.green.target_group_arn
  }

  condition {
    http_header {
      http_header_name = "X-test"
      values           = ["green"]
    }
  }
}

resource "aws_lb_listener_rule" "host_green_header" {
  listener_arn = aws_lb_listener.http.arn
  priority     = 2

  action {
    type             = "forward"
    target_group_arn = module.green.target_group_arn
  }

  condition {
    host_header {
      values = ["green.internal.local"]
    }
  }
}

resource "aws_route53_zone" "internal" {
  name          = "internal.local"
  force_destroy = true

  vpc {
    vpc_id = data.aws_vpc.existing.id
  }
}

resource "aws_route53_record" "green" {
  zone_id = aws_route53_zone.internal.zone_id
  name    = "green.internal.local"
  type    = "A"

  alias {
    name                   = aws_lb.main.dns_name
    zone_id                = aws_lb.main.zone_id
    evaluate_target_health = false
  }
}

resource "aws_ecs_cluster" "main" {
  name = "sample-cicd-cluster"
}

resource "aws_iam_role" "ecs_execution" {
  name = "sample-cicd-ecs-execution"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ecs-tasks.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "ecs_execution" {
  role       = aws_iam_role.ecs_execution.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

resource "aws_cloudwatch_log_group" "app" {
  name              = "/ecs/sample-cicd-app"
  retention_in_days = 7
}

resource "aws_security_group" "task" {
  name        = "sample-cicd-task-sg"
  description = "ECS tasks, traffic only from the ALB"
  vpc_id      = data.aws_vpc.existing.id

  ingress {
    description     = "Allow port 3000 from alb to ecs task"
    from_port       = 3000
    to_port         = 3000
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id]
  }

  egress {
    description = "Outbound for image pull and logs"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

module "blue" {
  source = "./modules/ecs"

  name                   = "blue"
  image                  = var.blue_image
  vpc_id                 = data.aws_vpc.existing.id
  cluster_id             = aws_ecs_cluster.main.id
  subnet_ids             = var.public_subnet_ids
  task_security_group_id = aws_security_group.task.id
  execution_role_arn     = aws_iam_role.ecs_execution.arn
  log_group_name         = aws_cloudwatch_log_group.app.name
  aws_region             = var.aws_region
  listener_arn           = aws_lb_listener.http.arn

}

module "green" {
  source = "./modules/ecs"

  name                   = "green"
  image                  = var.green_image
  vpc_id                 = data.aws_vpc.existing.id
  cluster_id             = aws_ecs_cluster.main.id
  subnet_ids             = var.public_subnet_ids
  task_security_group_id = aws_security_group.task.id
  execution_role_arn     = aws_iam_role.ecs_execution.arn
  log_group_name         = aws_cloudwatch_log_group.app.name
  aws_region             = var.aws_region
  listener_arn           = aws_lb_listener.http.arn

}