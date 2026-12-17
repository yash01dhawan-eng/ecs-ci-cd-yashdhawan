terraform {
  required_version = ">= 1.5"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0"
    }
  }
}

provider "aws" {
  region = var.region
}

# ---------------------------------------------------------------------------
# Existing pieces we reuse (not created or deleted by this stack):
#   - the default VPC and two of its public subnets
#   - the ECS cluster and the task definition revisions built in practice
#   - the task security group that already allows port 3000
# Everything below the data sources is created by `terraform apply`
# and removed by `terraform destroy`.
# ---------------------------------------------------------------------------

data "aws_vpc" "main" {
  id = var.vpc_id
}

data "aws_ecs_cluster" "main" {
  cluster_name = var.cluster_name
}

data "aws_ecs_task_definition" "blue" {
  task_definition = var.blue_task_definition
}

data "aws_ecs_task_definition" "green" {
  task_definition = var.green_task_definition
}

# --- ALB security group: public HTTP in, app port out to the tasks ---------
resource "aws_security_group" "alb" {
  name        = "sample-cicd-alb-sg"
  description = "ALB for ECS blue/green practice"
  vpc_id      = data.aws_vpc.main.id

  ingress {
    description = "HTTP from anywhere"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "To ECS tasks on the app port"
    from_port   = var.container_port
    to_port     = var.container_port
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# --- Target groups: empty address lists ECS fills with task IPs ------------
resource "aws_lb_target_group" "blue" {
  name        = "sample-cicd-blue"
  port        = var.container_port
  protocol    = "HTTP"
  target_type = "ip"
  vpc_id      = data.aws_vpc.main.id

  health_check {
    path = "/"
  }
}

resource "aws_lb_target_group" "green" {
  name        = "sample-cicd-green"
  port        = var.container_port
  protocol    = "HTTP"
  target_type = "ip"
  vpc_id      = data.aws_vpc.main.id

  health_check {
    path = "/"
  }
}

# --- ALB + listener ----------------------------------------------------------
resource "aws_lb" "main" {
  name               = "sample-cicd-alb"
  load_balancer_type = "application"
  internal           = false
  security_groups    = [aws_security_group.alb.id]
  subnets            = var.subnet_ids
}

resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.main.arn
  port              = 80
  protocol          = "HTTP"

  # Default: all public traffic to blue. Change weights to 9/1 for canary.
  default_action {
    type = "forward"

    forward {
      target_group {
        arn    = aws_lb_target_group.blue.arn
        weight = 9
      }

      target_group {
        arn    = aws_lb_target_group.green.arn
        weight = 0
      }

      stickiness {
        enabled = false
      }
    }
  }
}

# Priority 1: badge test -> green
resource "aws_lb_listener_rule" "x_test" {
  listener_arn = aws_lb_listener.http.arn
  priority     = 1

  condition {
    http_header {
      http_header_name = "X-Test"
      values           = ["green"]
    }
  }

  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.green.arn
  }
}

# Priority 2: internal name -> green (host header, not http header!)
resource "aws_lb_listener_rule" "internal_host" {
  listener_arn = aws_lb_listener.http.arn
  priority     = 2

  condition {
    host_header {
      values = ["green.internal.local"]
    }
  }

  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.green.arn
  }
}

# --- ECS services ------------------------------------------------------------
resource "aws_ecs_service" "blue" {
  name            = "sample-cicd-blue"
  cluster         = data.aws_ecs_cluster.main.id
  task_definition = data.aws_ecs_task_definition.blue.arn
  desired_count   = 1
  launch_type     = "FARGATE"

  deployment_minimum_healthy_percent = 100
  deployment_maximum_percent         = 200

  deployment_circuit_breaker {
    enable   = true
    rollback = true
  }

  network_configuration {
    subnets          = var.subnet_ids
    security_groups  = [var.task_security_group_id]
    assign_public_ip = true
  }

  load_balancer {
    target_group_arn = aws_lb_target_group.blue.arn
    container_name   = var.container_name
    container_port   = var.container_port
  }

  depends_on = [aws_lb_listener.http]
}

resource "aws_ecs_service" "green" {
  name            = "sample-cicd-green"
  cluster         = data.aws_ecs_cluster.main.id
  task_definition = data.aws_ecs_task_definition.green.arn
  desired_count   = 1
  launch_type     = "FARGATE"

  deployment_minimum_healthy_percent = 100
  deployment_maximum_percent         = 200

  deployment_circuit_breaker {
    enable   = true
    rollback = true
  }

  network_configuration {
    subnets          = var.subnet_ids
    security_groups  = [var.task_security_group_id]
    assign_public_ip = true
  }

  load_balancer {
    target_group_arn = aws_lb_target_group.green.arn
    container_name   = var.container_name
    container_port   = var.container_port
  }

  depends_on = [aws_lb_listener.http]
}

# --- Private DNS: name only resolves inside the VPC --------------------------
resource "aws_route53_zone" "internal" {
  name          = "internal.local"
  force_destroy = true

  vpc {
    vpc_id = data.aws_vpc.main.id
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
