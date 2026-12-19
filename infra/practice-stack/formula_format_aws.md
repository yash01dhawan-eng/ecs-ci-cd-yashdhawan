resource "label_1" "label_2" {
  setting = value
}

resource "s3_bucket" "practice" {
  bucket = "yash_practice_bucket"
}

resource "alb_target_group" "blue" {
  name = "sample-cicd-blue"
}

provider "aws" {
  region = "us-east-1"
}


###############################################################################
# AWS TERRAFORM HANDY REFERENCE — formula.tf
#
# Purpose:
#   A practical, copy/paste reference for common AWS Terraform resources.
#   Each section contains a resource formula and a complete illustrative
#   example, with comments explaining the important arguments.
#
# IMPORTANT:
#   1) This is a REFERENCE library, not one deployable stack.
#   2) Do not uncomment/apply every example at once. Many examples are
#      independent and some require existing files, IAM policies, certificates,
#      subnet groups, AMIs, account IDs, or other infrastructure.
#   3) Replace all PLACEHOLDER values before applying.
#   4) "All arguments" cannot be meaningfully combined into one resource block:
#      AWS provider arguments are resource-specific, and many are mutually
#      exclusive or computed by AWS. See the provider schema command at the end.
#   5) Examples use AWS provider v6.x. Pin/test a version suitable for your
#      environment before production use.
#
# Universal formula:
#   resource "aws_RESOURCE_TYPE" "LOCAL_LABEL" {
#     argument = value
#   }
#
# Local label is a Terraform identifier; it is NOT the AWS resource name.
###############################################################################


###############################################################################
# 01. COMPUTE — EC2, AMI, KEY PAIR, LAUNCH TEMPLATE, AUTO SCALING
###############################################################################

# Formula:
# resource "aws_instance" "LABEL" {
#   ami           = "AMI_ID"
#   instance_type = "INSTANCE_TYPE"
# }
#
# Example: EC2 instance. Replace AMI with one valid in your selected region.
resource "aws_instance" "example_ec2" {
  ami           = "ami-0123456789abcdef0"    # AMI ID in ap-south-1; placeholder
  instance_type = "t3.micro"                 # EC2 size
  subnet_id     = "subnet-0123456789abcdef0" # Existing subnet ID; placeholder

  tags = {
    Name        = "practice-ec2"
    Environment = "learning"
  }
}

# Formula:
# resource "aws_key_pair" "LABEL" {
#   key_name   = "KEY_NAME"
#   public_key = file("PATH_TO_PUBLIC_KEY")
# }
resource "aws_key_pair" "example_key" {
  key_name   = "practice-key"
  public_key = file("~/.ssh/id_ed25519.pub")
}

# Formula:
# resource "aws_launch_template" "LABEL" {
#   name_prefix   = "PREFIX"
#   image_id      = "AMI_ID"
#   instance_type = "INSTANCE_TYPE"
# }
resource "aws_launch_template" "example_lt" {
  name_prefix   = "practice-"
  image_id      = "ami-0123456789abcdef0" # Replace with a real regional AMI
  instance_type = "t3.micro"

  tag_specifications {
    resource_type = "instance"
    tags = {
      Name = "practice-asg-instance"
    }
  }
}

# Formula:
# resource "aws_autoscaling_group" "LABEL" {
#   name                = "NAME"
#   min_size            = NUMBER
#   max_size            = NUMBER
#   desired_capacity    = NUMBER
#   vpc_zone_identifier = ["SUBNET_ID"]
#   launch_template { id = LT_ID; version = "$Latest" }
# }
resource "aws_autoscaling_group" "example_asg" {
  name                = "practice-asg"
  min_size            = 1
  max_size            = 2
  desired_capacity    = 1
  vpc_zone_identifier = ["subnet-0123456789abcdef0"] # Existing subnet

  launch_template {
    id      = aws_launch_template.example_lt.id
    version = "$Latest"
  }

  tag {
    key                 = "Name"
    value               = "practice-asg"
    propagate_at_launch = true
  }
}

# Formula:
# resource "aws_ami_from_instance" "LABEL" {
#   name               = "AMI_NAME"
#   source_instance_id = INSTANCE_ID
# }
resource "aws_ami_from_instance" "example_ami" {
  name               = "practice-ami"
  source_instance_id = "i-0123456789abcdef0" # Existing EC2 instance
}

###############################################################################
# 02. NETWORKING — VPC, SUBNETS, ROUTING, NAT, ENDPOINTS, PEERING
###############################################################################

# Formula:
# resource "aws_vpc" "LABEL" { cidr_block = "CIDR" }
resource "aws_vpc" "example_vpc" {
  cidr_block           = "10.20.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = { Name = "practice-vpc" }
}

# Formula:
# resource "aws_subnet" "LABEL" {
#   vpc_id = VPC_ID
#   cidr_block = "CIDR"
#   availability_zone = "AZ"
# }
resource "aws_subnet" "example_public_a" {
  vpc_id                  = aws_vpc.example_vpc.id
  cidr_block              = "10.20.1.0/24"
  availability_zone       = "ap-south-1a"
  map_public_ip_on_launch = true
  tags                    = { Name = "public-a" }
}

resource "aws_subnet" "example_public_b" {
  vpc_id                  = aws_vpc.example_vpc.id
  cidr_block              = "10.20.2.0/24"
  availability_zone       = "ap-south-1b"
  map_public_ip_on_launch = true
  tags                    = { Name = "public-b" }
}

# Formula:
# resource "aws_internet_gateway" "LABEL" { vpc_id = VPC_ID }
resource "aws_internet_gateway" "example_igw" {
  vpc_id = aws_vpc.example_vpc.id
  tags   = { Name = "practice-igw" }
}

# Formula:
# resource "aws_route_table" "LABEL" {
#   vpc_id = VPC_ID
#   route { cidr_block = "0.0.0.0/0"; gateway_id = IGW_ID }
# }
resource "aws_route_table" "example_public_rt" {
  vpc_id = aws_vpc.example_vpc.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.example_igw.id
  }

  tags = { Name = "public-route-table" }
}

# Formula:
# resource "aws_route_table_association" "LABEL" {
#   subnet_id = SUBNET_ID
#   route_table_id = ROUTE_TABLE_ID
# }
resource "aws_route_table_association" "example_public_a_assoc" {
  subnet_id      = aws_subnet.example_public_a.id
  route_table_id = aws_route_table.example_public_rt.id
}

resource "aws_route_table_association" "example_public_b_assoc" {
  subnet_id      = aws_subnet.example_public_b.id
  route_table_id = aws_route_table.example_public_rt.id
}

# Formula:
# resource "aws_eip" "LABEL" { domain = "vpc" }
resource "aws_eip" "example_nat_eip" {
  domain = "vpc"
  tags   = { Name = "practice-nat-eip" }
}

# Formula:
# resource "aws_nat_gateway" "LABEL" {
#   allocation_id = EIP_ALLOCATION_ID
#   subnet_id     = PUBLIC_SUBNET_ID
# }
resource "aws_nat_gateway" "example_nat" {
  allocation_id = aws_eip.example_nat_eip.id
  subnet_id     = aws_subnet.example_public_a.id
  depends_on    = [aws_internet_gateway.example_igw]
}

# Formula:
# resource "aws_network_acl" "LABEL" { vpc_id = VPC_ID }
resource "aws_network_acl" "example_nacl" {
  vpc_id = aws_vpc.example_vpc.id
  ingress {
    protocol   = "tcp"
    rule_no    = 100
    action     = "allow"
    cidr_block = "10.20.0.0/16"
    from_port  = 443
    to_port    = 443
  }
  egress {
    protocol   = "-1"
    rule_no    = 100
    action     = "allow"
    cidr_block = "0.0.0.0/0"
    from_port  = 0
    to_port    = 0
  }
  tags = { Name = "practice-nacl" }
}

# Formula:
# resource "aws_security_group" "LABEL" {
#   name = "NAME"; description = "DESCRIPTION"; vpc_id = VPC_ID
#   ingress { from_port = PORT; to_port = PORT; protocol = "tcp"; cidr_blocks = [] }
#   egress  { from_port = 0; to_port = 0; protocol = "-1"; cidr_blocks = [] }
# }
resource "aws_security_group" "example_web_sg" {
  name        = "practice-web-sg"
  description = "Allow HTTP and HTTPS inbound"
  vpc_id      = aws_vpc.example_vpc.id

  ingress {
    description = "HTTP"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  ingress {
    description = "HTTPS"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
  tags = { Name = "practice-web-sg" }
}

# Formula:
# resource "aws_vpc_endpoint" "LABEL" {
#   vpc_id = VPC_ID; service_name = "com.amazonaws.REGION.SERVICE"
#   vpc_endpoint_type = "Gateway" or "Interface"
# }
resource "aws_vpc_endpoint" "example_s3_endpoint" {
  vpc_id            = aws_vpc.example_vpc.id
  service_name      = "com.amazonaws.ap-south-1.s3"
  vpc_endpoint_type = "Gateway"
  route_table_ids   = [aws_route_table.example_public_rt.id]
  tags              = { Name = "practice-s3-endpoint" }
}

# Formula:
# resource "aws_vpc_peering_connection" "LABEL" {
#   vpc_id = REQUESTER_VPC_ID; peer_vpc_id = ACCEPTER_VPC_ID
#   auto_accept = true
# }
# Example intentionally omitted: requires a second existing VPC and routing
# on both sides. Use aws_vpc_peering_connection_options and routes as needed.

###############################################################################
# 03. LOAD BALANCING — ALB/NLB, TARGET GROUP, LISTENER, LISTENER RULE
###############################################################################

# Formula:
# resource "aws_lb" "LABEL" {
#   name = "NAME"; internal = false
#   load_balancer_type = "application" | "network" | "gateway"
#   security_groups = [SG_IDS]; subnets = [SUBNET_IDS]
# }
resource "aws_lb" "example_alb" {
  name               = "practice-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.example_web_sg.id]
  subnets            = [aws_subnet.example_public_a.id, aws_subnet.example_public_b.id]
  tags               = { Name = "practice-alb" }
}

# Formula:
# resource "aws_lb_target_group" "LABEL" {
#   name = "NAME"; port = PORT; protocol = "HTTP"; vpc_id = VPC_ID
#   target_type = "instance" | "ip" | "lambda" | "alb"
#   health_check { path = "/"; matcher = "200" }
# }
resource "aws_lb_target_group" "example_tg" {
  name        = "practice-targets"
  port        = 80
  protocol    = "HTTP"
  vpc_id      = aws_vpc.example_vpc.id
  target_type = "instance"

  health_check {
    enabled             = true
    path                = "/"
    protocol            = "HTTP"
    matcher             = "200-399"
    interval            = 30
    healthy_threshold   = 2
    unhealthy_threshold = 3
  }
}

# Formula:
# resource "aws_lb_target_group_attachment" "LABEL" {
#   target_group_arn = TG_ARN; target_id = INSTANCE_ID; port = PORT
# }
# Example: requires an existing EC2 instance ID.
resource "aws_lb_target_group_attachment" "example_tg_attachment" {
  target_group_arn = aws_lb_target_group.example_tg.arn
  target_id        = "i-0123456789abcdef0" # Replace with existing instance ID
  port             = 80
}

# Formula:
# resource "aws_lb_listener" "LABEL" {
#   load_balancer_arn = LB_ARN; port = PORT; protocol = "HTTP"
#   default_action { type = "forward"; target_group_arn = TG_ARN }
# }
resource "aws_lb_listener" "example_http_listener" {
  load_balancer_arn = aws_lb.example_alb.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.example_tg.arn
  }
}

# Formula:
# resource "aws_lb_listener_rule" "LABEL" {
#   listener_arn = LISTENER_ARN; priority = NUMBER
#   action { type = "forward"; target_group_arn = TG_ARN }
#   condition { path_pattern { values = ["/path/*"] } }
# }
resource "aws_lb_listener_rule" "example_path_rule" {
  listener_arn = aws_lb_listener.example_http_listener.arn
  priority     = 100

  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.example_tg.arn
  }
  condition {
    path_pattern {
      values = ["/app/*"]
    }
  }
}

# NLB formula is the same aws_lb resource with load_balancer_type = "network".
# For NLB, use appropriate subnets, target group protocol and health checks.
# Gateway Load Balancer uses load_balancer_type = "gateway".

###############################################################################
# 04. STORAGE — S3, EBS, EFS, FSx, BACKUP
###############################################################################

# Formula:
# resource "aws_s3_bucket" "LABEL" { bucket = "GLOBALLY_UNIQUE_BUCKET_NAME" }
resource "aws_s3_bucket" "example_bucket" {
  bucket = "replace-with-globally-unique-bucket-name-12345"
  tags   = { Name = "practice-bucket" }
}

# Formula:
# resource "aws_s3_bucket_versioning" "LABEL" {
#   bucket = BUCKET_ID
#   versioning_configuration { status = "Enabled" }
# }
resource "aws_s3_bucket_versioning" "example_versioning" {
  bucket = aws_s3_bucket.example_bucket.id
  versioning_configuration {
    status = "Enabled"
  }
}

# Formula:
# resource "aws_s3_bucket_server_side_encryption_configuration" "LABEL" {
#   bucket = BUCKET_ID
#   rule { apply_server_side_encryption_by_default { sse_algorithm = "AES256" } }
# }
resource "aws_s3_bucket_server_side_encryption_configuration" "example_encryption" {
  bucket = aws_s3_bucket.example_bucket.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# Formula:
# resource "aws_s3_bucket_public_access_block" "LABEL" {
#   bucket = BUCKET_ID
#   block_public_acls = true; block_public_policy = true
#   ignore_public_acls = true; restrict_public_buckets = true
# }
resource "aws_s3_bucket_public_access_block" "example_public_block" {
  bucket                  = aws_s3_bucket.example_bucket.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Formula:
# resource "aws_ebs_volume" "LABEL" {
#   availability_zone = "AZ"; size = SIZE_GIB; type = "gp3"
# }
resource "aws_ebs_volume" "example_ebs" {
  availability_zone = "ap-south-1a"
  size              = 10
  type              = "gp3"
  encrypted         = true
  tags              = { Name = "practice-ebs" }
}

# Formula:
# resource "aws_efs_file_system" "LABEL" { creation_token = "TOKEN"; encrypted = true }
resource "aws_efs_file_system" "example_efs" {
  creation_token = "practice-efs"
  encrypted      = true
  tags           = { Name = "practice-efs" }
}

# Formula:
# resource "aws_efs_mount_target" "LABEL" {
#   file_system_id = EFS_ID; subnet_id = SUBNET_ID; security_groups = [SG_ID]
# }
# Requires an EFS-compatible security group allowing NFS (TCP/2049).
resource "aws_efs_mount_target" "example_efs_mount" {
  file_system_id  = aws_efs_file_system.example_efs.id
  subnet_id       = aws_subnet.example_public_a.id
  security_groups = [aws_security_group.example_web_sg.id] # Configure NFS ingress
}

###############################################################################
# 05. IAM & SECURITY — ROLE, POLICY, ATTACHMENT, INSTANCE PROFILE, KMS, SECRET
###############################################################################

# Formula:
# resource "aws_iam_role" "LABEL" {
#   name = "ROLE_NAME"; assume_role_policy = jsonencode({...})
# }
resource "aws_iam_role" "example_ec2_role" {
  name = "practice-ec2-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

# Formula:
# resource "aws_iam_policy" "LABEL" {
#   name = "POLICY_NAME"; policy = jsonencode({...})
# }
resource "aws_iam_policy" "example_s3_read_policy" {
  name = "practice-s3-read-policy"
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["s3:ListBucket", "s3:GetObject"]
      Resource = ["arn:aws:s3:::example-bucket", "arn:aws:s3:::example-bucket/*"]
    }]
  })
}

# Formula:
# resource "aws_iam_role_policy_attachment" "LABEL" {
#   role = ROLE_NAME; policy_arn = POLICY_ARN
# }
resource "aws_iam_role_policy_attachment" "example_role_policy" {
  role       = aws_iam_role.example_ec2_role.name
  policy_arn = aws_iam_policy.example_s3_read_policy.arn
}

# Formula:
# resource "aws_iam_instance_profile" "LABEL" { name = "PROFILE"; role = ROLE_NAME }
resource "aws_iam_instance_profile" "example_profile" {
  name = "practice-instance-profile"
  role = aws_iam_role.example_ec2_role.name
}

# Formula:
# resource "aws_kms_key" "LABEL" { description = "DESCRIPTION"; enable_key_rotation = true }
resource "aws_kms_key" "example_kms" {
  description         = "Practice KMS key"
  enable_key_rotation = true
  tags                = { Name = "practice-kms" }
}

# Formula:
# resource "aws_secretsmanager_secret" "LABEL" { name = "SECRET_NAME" }
resource "aws_secretsmanager_secret" "example_secret" {
  name                    = "practice/application-secret"
  recovery_window_in_days = 7
}

# Formula:
# resource "aws_secretsmanager_secret_version" "LABEL" {
#   secret_id = SECRET_ID; secret_string = "SECRET_VALUE"
# }
# Do not put real secrets in source control or plain-text .tf files.
resource "aws_secretsmanager_secret_version" "example_secret_value" {
  secret_id     = aws_secretsmanager_secret.example_secret.id
  secret_string = jsonencode({ username = "example-user", password = "REPLACE_ME" })
}

###############################################################################
# 06. CONTAINERS — ECR, ECS CLUSTER, TASK DEFINITION, SERVICE
###############################################################################

# Formula:
# resource "aws_ecr_repository" "LABEL" { name = "REPOSITORY"; image_tag_mutability = "MUTABLE" }
resource "aws_ecr_repository" "example_ecr" {
  name                 = "practice-repository"
  image_tag_mutability = "IMMUTABLE"
  image_scanning_configuration {
    scan_on_push = true
  }
  tags = { Name = "practice-ecr" }
}

# Formula:
# resource "aws_ecs_cluster" "LABEL" { name = "CLUSTER_NAME" }
resource "aws_ecs_cluster" "example_ecs_cluster" {
  name = "practice-ecs-cluster"
}

# Formula:
# resource "aws_ecs_task_definition" "LABEL" {
#   family = "FAMILY"; requires_compatibilities = ["FARGATE"]
#   network_mode = "awsvpc"; cpu = "256"; memory = "512"
#   execution_role_arn = ROLE_ARN; container_definitions = jsonencode([...])
# }
resource "aws_ecs_task_definition" "example_task" {
  family                   = "practice-task"
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = "256"
  memory                   = "512"
  execution_role_arn       = "arn:aws:iam::123456789012:role/ecsTaskExecutionRole" # Replace

  container_definitions = jsonencode([{
    name      = "web"
    image     = "public.ecr.aws/nginx/nginx:latest"
    essential = true
    portMappings = [{
      containerPort = 80
      hostPort      = 80
      protocol      = "tcp"
    }]
  }])
}

# Formula:
# resource "aws_ecs_service" "LABEL" {
#   name = "SERVICE"; cluster = CLUSTER_ARN; task_definition = TASK_ARN
#   desired_count = 1; launch_type = "FARGATE"
#   network_configuration { subnets = []; security_groups = []; assign_public_ip = true }
# }
# Requires task execution role, valid task definition and suitable network setup.

###############################################################################
# 07. SERVERLESS — LAMBDA, API GATEWAY, EVENTBRIDGE, STEP FUNCTIONS
###############################################################################

# Formula:
# resource "aws_lambda_function" "LABEL" {
#   function_name = "NAME"; role = ROLE_ARN; handler = "index.handler"
#   runtime = "python3.12"; filename = "lambda.zip"
# }
# Requires a real deployment ZIP file and Lambda execution role.
resource "aws_lambda_function" "example_lambda" {
  function_name = "practice-lambda"
  role          = "arn:aws:iam::123456789012:role/practice-lambda-role" # Replace
  handler       = "index.handler"
  runtime       = "python3.12"
  filename      = "lambda.zip" # Create this deployment package first
  timeout       = 10
  memory_size   = 128
}

# Formula:
# resource "aws_apigatewayv2_api" "LABEL" {
#   name = "API_NAME"; protocol_type = "HTTP"
# }
resource "aws_apigatewayv2_api" "example_http_api" {
  name          = "practice-http-api"
  protocol_type = "HTTP"
}

# Formula:
# resource "aws_apigatewayv2_stage" "LABEL" {
#   api_id = API_ID; name = "$default"; auto_deploy = true
# }
resource "aws_apigatewayv2_stage" "example_api_stage" {
  api_id      = aws_apigatewayv2_api.example_http_api.id
  name        = "$default"
  auto_deploy = true
}

# Formula:
# resource "aws_cloudwatch_event_bus" "LABEL" { name = "BUS_NAME" }
resource "aws_cloudwatch_event_bus" "example_event_bus" {
  name = "practice-event-bus"
}

# Formula:
# resource "aws_sfn_state_machine" "LABEL" {
#   name = "STATE_MACHINE"; role_arn = ROLE_ARN; definition = jsonencode({...})
# }
# Requires an IAM role trusted by states.amazonaws.com.
resource "aws_sfn_state_machine" "example_state_machine" {
  name     = "practice-state-machine"
  role_arn = "arn:aws:iam::123456789012:role/practice-stepfunctions-role" # Replace
  definition = jsonencode({
    Comment = "Minimal example workflow"
    StartAt = "Pass"
    States = {
      Pass = { Type = "Pass", End = true }
    }
  })
}

###############################################################################
# 08. DATABASES — RDS, SUBNET GROUP, PARAMETER GROUP, DYNAMODB, ELASTICACHE
###############################################################################

# Formula:
# resource "aws_db_subnet_group" "LABEL" {
#   name = "NAME"; subnet_ids = [SUBNET_IDS]
# }
resource "aws_db_subnet_group" "example_db_subnets" {
  name       = "practice-db-subnets"
  subnet_ids = [aws_subnet.example_public_a.id, aws_subnet.example_public_b.id]
}

# Formula:
# resource "aws_db_instance" "LABEL" {
#   identifier = "DB_NAME"; engine = "mysql"; instance_class = "db.t3.micro"
#   allocated_storage = 20; username = "USER"; password = "PASSWORD"
#   db_subnet_group_name = DB_SUBNET_GROUP; skip_final_snapshot = true
# }
# For production use private DB subnets, secret-managed credentials, backups,
# encryption, monitoring and deletion protection. This is a learning example.
resource "aws_db_instance" "example_rds" {
  identifier              = "practice-mysql-db"
  engine                  = "mysql"
  engine_version          = "8.0"
  instance_class          = "db.t3.micro"
  allocated_storage       = 20
  storage_type            = "gp3"
  username                = "dbadmin"
  password                = "REPLACE_WITH_SECRET"
  db_subnet_group_name    = aws_db_subnet_group.example_db_subnets.name
  vpc_security_group_ids  = [aws_security_group.example_web_sg.id]
  publicly_accessible     = false
  backup_retention_period = 1
  skip_final_snapshot     = true
}

# Formula:
# resource "aws_dynamodb_table" "LABEL" {
#   name = "TABLE"; billing_mode = "PAY_PER_REQUEST"; hash_key = "id"
#   attribute { name = "id"; type = "S" }
# }
resource "aws_dynamodb_table" "example_dynamodb" {
  name         = "practice-dynamodb"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "id"

  attribute {
    name = "id"
    type = "S"
  }

  tags = { Name = "practice-dynamodb" }
}

# Formula:
# resource "aws_elasticache_subnet_group" "LABEL" {
#   name = "NAME"; subnet_ids = [SUBNET_IDS]
# }
resource "aws_elasticache_subnet_group" "example_cache_subnets" {
  name       = "practice-cache-subnets"
  subnet_ids = [aws_subnet.example_public_a.id, aws_subnet.example_public_b.id]
}

###############################################################################
# 09. MESSAGING — SQS, SNS, SUBSCRIPTION, QUEUE POLICY
###############################################################################

# Formula:
# resource "aws_sqs_queue" "LABEL" {
#   name = "QUEUE_NAME"; visibility_timeout_seconds = 30
#   message_retention_seconds = 345600
# }
resource "aws_sqs_queue" "example_queue" {
  name                       = "practice-queue"
  visibility_timeout_seconds = 30
  message_retention_seconds  = 345600
}

# Formula:
# resource "aws_sns_topic" "LABEL" { name = "TOPIC_NAME" }
resource "aws_sns_topic" "example_topic" {
  name = "practice-topic"
}

# Formula:
# resource "aws_sns_topic_subscription" "LABEL" {
#   topic_arn = TOPIC_ARN; protocol = "email"; endpoint = "EMAIL_ADDRESS"
# }
resource "aws_sns_topic_subscription" "example_email_subscription" {
  topic_arn = aws_sns_topic.example_topic.arn
  protocol  = "email"
  endpoint  = "replace-with-your-email@example.com"
}

###############################################################################
# 10. MONITORING & AUDIT — CLOUDWATCH LOGS, METRIC ALARM, CLOUDTRAIL
###############################################################################

# Formula:
# resource "aws_cloudwatch_log_group" "LABEL" {
#   name = "LOG_GROUP"; retention_in_days = DAYS
# }
resource "aws_cloudwatch_log_group" "example_log_group" {
  name              = "/practice/application"
  retention_in_days = 14
}

# Formula:
# resource "aws_cloudwatch_metric_alarm" "LABEL" {
#   alarm_name = "NAME"; comparison_operator = "GreaterThanThreshold"
#   evaluation_periods = 2; metric_name = "CPUUtilization"
#   namespace = "AWS/EC2"; period = 300; statistic = "Average"
#   threshold = 80; dimensions = { InstanceId = "INSTANCE_ID" }
# }
resource "aws_cloudwatch_metric_alarm" "example_cpu_alarm" {
  alarm_name          = "practice-high-cpu"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = 300
  statistic           = "Average"
  threshold           = 80
  dimensions          = { InstanceId = "i-0123456789abcdef0" } # Replace
}

# Formula:
# resource "aws_cloudtrail" "LABEL" {
#   name = "TRAIL"; s3_bucket_name = BUCKET_NAME
#   include_global_service_events = true; is_multi_region_trail = true
# }
# Requires an appropriately configured S3 bucket policy for CloudTrail.
resource "aws_cloudtrail" "example_trail" {
  name                          = "practice-trail"
  s3_bucket_name                = "replace-with-cloudtrail-destination-bucket"
  include_global_service_events = true
  is_multi_region_trail         = true
  enable_logging                = true
}

###############################################################################
# 11. DNS & CDN — ROUTE 53, RECORD, CLOUDFRONT
###############################################################################

# Formula:
# resource "aws_route53_zone" "LABEL" { name = "DOMAIN_NAME" }
resource "aws_route53_zone" "example_zone" {
  name = "example.com" # Use a domain you own
}

# Formula:
# resource "aws_route53_record" "LABEL" {
#   zone_id = ZONE_ID; name = "HOST"; type = "A"; ttl = 300
#   records = ["IP_ADDRESS"]
# }
resource "aws_route53_record" "example_record" {
  zone_id = aws_route53_zone.example_zone.zone_id
  name    = "app.example.com"
  type    = "A"
  ttl     = 300
  records = ["203.0.113.10"] # Documentation-only IP; replace
}

# Formula:
# resource "aws_cloudfront_distribution" "LABEL" {
#   enabled = true
#   origin { domain_name = "ORIGIN_DOMAIN"; origin_id = "ORIGIN_ID" }
#   default_cache_behavior { target_origin_id = "ORIGIN_ID"; viewer_protocol_policy = "redirect-to-https"; ... }
#   restrictions { geo_restriction { restriction_type = "none" } }
#   viewer_certificate { cloudfront_default_certificate = true }
# }
# CloudFront requires a full origin/cache behavior configuration; consult the
# resource docs for S3 OAC, custom origins, certificates and policies.

###############################################################################
# 12. DEVELOPER TOOLS — CODEBUILD, CODEPIPELINE, CODEDEPLOY, CODEARTIFACT
###############################################################################

# Formula:
# resource "aws_codebuild_project" "LABEL" {
#   name = "PROJECT"; service_role = ROLE_ARN
#   artifacts { type = "NO_ARTIFACTS" }
#   environment { compute_type = "BUILD_GENERAL1_SMALL"; image = "BUILD_IMAGE"; type = "LINUX_CONTAINER" }
#   source { type = "GITHUB"; location = "REPOSITORY_URL" }
# }
# A working CodeBuild project also needs a valid IAM service role and source.
resource "aws_codeartifact_domain" "example_domain" {
  domain = "practice-domain"
}

# Formula:
# resource "aws_codeartifact_repository" "LABEL" {
#   repository = "REPOSITORY"; domain = DOMAIN_NAME
# }
resource "aws_codeartifact_repository" "example_artifact_repo" {
  repository = "practice-repository"
  domain     = aws_codeartifact_domain.example_domain.domain
}

###############################################################################
# 13. ENCRYPTION CERTIFICATES & WEB SECURITY — ACM, WAF
###############################################################################

# Formula:
# resource "aws_acm_certificate" "LABEL" {
#   domain_name = "DOMAIN"; validation_method = "DNS"
# }
# Requires a domain you control and DNS validation records.
resource "aws_acm_certificate" "example_certificate" {
  domain_name       = "example.com"
  validation_method = "DNS"
  lifecycle {
    create_before_destroy = true
  }
}

# Formula:
# resource "aws_wafv2_web_acl" "LABEL" {
#   name = "NAME"; scope = "REGIONAL" or "CLOUDFRONT"
#   default_action { allow {} }
#   visibility_config { cloudwatch_metrics_enabled = true; metric_name = "NAME"; sampled_requests_enabled = true }
# }
resource "aws_wafv2_web_acl" "example_waf" {
  name  = "practice-web-acl"
  scope = "REGIONAL"

  default_action {
    allow {}
  }

  visibility_config {
    cloudwatch_metrics_enabled = true
    metric_name                = "practice-waf"
    sampled_requests_enabled   = true
  }
}

###############################################################################
# 14. BACKUP & SYSTEMS MANAGEMENT
###############################################################################

# Formula:
# resource "aws_backup_vault" "LABEL" { name = "VAULT_NAME" }
resource "aws_backup_vault" "example_backup_vault" {
  name = "practice-backup-vault"
}

# Formula:
# resource "aws_ssm_parameter" "LABEL" {
#   name = "PARAMETER_NAME"; type = "String"; value = "VALUE"
# }
resource "aws_ssm_parameter" "example_parameter" {
  name  = "/practice/app/environment"
  type  = "String"
  value = "dev"
}

###############################################################################
# 15. OUTPUTS — EXAMPLES OF READING RESOURCE ATTRIBUTES
###############################################################################

output "vpc_id" {
  value = aws_vpc.example_vpc.id
}

output "public_subnet_a_id" {
  value = aws_subnet.example_public_a.id
}

output "alb_dns_name" {
  value = aws_lb.example_alb.dns_name
}

output "s3_bucket_name" {
  value = aws_s3_bucket.example_bucket.bucket
}

###############################################################################
# 16. OTHER AWS SERVICES / RESOURCE FAMILIES TO LOOK UP IN THE PROVIDER
#
# This file is a handy starter reference, NOT an exhaustive 1,700+ resource
# export. The AWS provider also contains many resource families not expanded
# here, including (non-exhaustive):
#
# AppConfig, AppFlow, AppIntegrations, AppMesh, AppRunner, AppSync,
# Athena, Audit Manager, Auto Scaling policies/schedules/lifecycle hooks,
# Batch, Bedrock, Budgets, Chime, Clean Rooms, CloudFormation, CloudFront
# functions/origin access controls/policies, CloudHSM, Cloud Map,
# CloudWatch dashboards/composite alarms/log metric filters/subscriptions,
# Cognito, Comprehend, Config, Connect, Control Tower, DataSync, DAX,
# Detective, Device Farm, Directory Service, DMS, DocumentDB, DS,
# EKS addons/node groups/identity providers, Elastic Beanstalk, Elastic
# Transcoder, Elasticsearch/OpenSearch, EMR, FSx, GameLift, Global
# Accelerator, Glue, GuardDuty, Inspector, IoT, Kendra, Keyspaces,
# Lake Formation, Lex, License Manager, Macie, Managed Grafana,
# Managed Prometheus, MemoryDB, MSK, MQ, Neptune, Network Firewall,
# Organizations, Pinpoint, Private CA, QLDB, RAM, Redshift, Rekognition,
# Resilience Hub, Resource Explorer, SageMaker, Scheduler, Security Hub,
# Service Catalog, Service Discovery, SES, Shield, Signer, Transfer Family,
# Verified Permissions, WorkSpaces, X-Ray and many service-specific
# sub-resources.
#
# For each family, the exact Terraform resource type and every argument must
# be taken from the installed provider schema / versioned Registry docs.
###############################################################################

###############################################################################
# 17. HOW TO GET THE EXACT COMPLETE ARGUMENT SCHEMA FOR YOUR INSTALLED VERSION
#
# Run from this project directory:
#
#   terraform init
#   terraform providers schema -json > aws-provider-schema.json
#
# This exports every resource schema exposed by the installed AWS provider,
# including required/optional/computed attributes and nested block schemas.
# It does NOT generate complete working examples automatically.
#
# Handy commands:
#   terraform fmt
#   terraform validate
#   terraform plan
#
# .gitignore suggestions:
#   .terraform/
#   *.tfstate
#   *.tfstate.*
#   *.tfvars
#   *.tfvars.json
#   *.tfplan
#   crash.log
#
# Keep .terraform.lock.hcl committed. Do not commit real secrets or state files.
###############################################################################
resource "aws_instance" "example_ec2" {
  ami           = "ami-0123456789abcdef0"    # AMI ID in ap-south-1; placeholder
  instance_type = "t3.micro"                 # EC2 size
  subnet_id     = "subnet-0123456789abcdef0" # Existing subnet ID; placeholder

  tags = {
    Name        = "practice-ec2"
    Environment = "learning"
  }
}

# Formula:
# resource "aws_key_pair" "LABEL" {
#   key_name   = "KEY_NAME"
#   public_key = file("PATH_TO_PUBLIC_KEY")
# }
resource "aws_key_pair" "example_key" {
  key_name   = "practice-key"
  public_key = file("~/.ssh/id_ed25519.pub")
}

# Formula:
# resource "aws_launch_template" "LABEL" {
#   name_prefix   = "PREFIX"
#   image_id      = "AMI_ID"
#   instance_type = "INSTANCE_TYPE"
# }
resource "aws_launch_template" "example_lt" {
  name_prefix   = "practice-"
  image_id      = "ami-0123456789abcdef0" # Replace with a real regional AMI
  instance_type = "t3.micro"

  tag_specifications {
    resource_type = "instance"
    tags = {
      Name = "practice-asg-instance"
    }
  }
}

# Formula:
# resource "aws_autoscaling_group" "LABEL" {
#   name                = "NAME"
#   min_size            = NUMBER
#   max_size            = NUMBER
#   desired_capacity    = NUMBER
#   vpc_zone_identifier = ["SUBNET_ID"]
#   launch_template { id = LT_ID; version = "$Latest" }
# }
resource "aws_autoscaling_group" "example_asg" {
  name                = "practice-asg"
  min_size            = 1
  max_size            = 2
  desired_capacity    = 1
  vpc_zone_identifier = ["subnet-0123456789abcdef0"] # Existing subnet

  launch_template {
    id      = aws_launch_template.example_lt.id
    version = "$Latest"
  }

  tag {
    key                 = "Name"
    value               = "practice-asg"
    propagate_at_launch = true
  }
}

# Formula:
# resource "aws_ami_from_instance" "LABEL" {
#   name               = "AMI_NAME"
#   source_instance_id = INSTANCE_ID
# }
resource "aws_ami_from_instance" "example_ami" {
  name               = "practice-ami"
  source_instance_id = "i-0123456789abcdef0" # Existing EC2 instance
}

###############################################################################
# 02. NETWORKING — VPC, SUBNETS, ROUTING, NAT, ENDPOINTS, PEERING
###############################################################################

# Formula:
# resource "aws_vpc" "LABEL" { cidr_block = "CIDR" }
resource "aws_vpc" "example_vpc" {
  cidr_block           = "10.20.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = { Name = "practice-vpc" }
}

# Formula:
# resource "aws_subnet" "LABEL" {
#   vpc_id = VPC_ID
#   cidr_block = "CIDR"
#   availability_zone = "AZ"
# }
resource "aws_subnet" "example_public_a" {
  vpc_id                  = aws_vpc.example_vpc.id
  cidr_block              = "10.20.1.0/24"
  availability_zone       = "ap-south-1a"
  map_public_ip_on_launch = true
  tags                    = { Name = "public-a" }
}

resource "aws_subnet" "example_public_b" {
  vpc_id                  = aws_vpc.example_vpc.id
  cidr_block              = "10.20.2.0/24"
  availability_zone       = "ap-south-1b"
  map_public_ip_on_launch = true
  tags                    = { Name = "public-b" }
}

# Formula:
# resource "aws_internet_gateway" "LABEL" { vpc_id = VPC_ID }
resource "aws_internet_gateway" "example_igw" {
  vpc_id = aws_vpc.example_vpc.id
  tags   = { Name = "practice-igw" }
}

# Formula:
# resource "aws_route_table" "LABEL" {
#   vpc_id = VPC_ID
#   route { cidr_block = "0.0.0.0/0"; gateway_id = IGW_ID }
# }
resource "aws_route_table" "example_public_rt" {
  vpc_id = aws_vpc.example_vpc.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.example_igw.id
  }

  tags = { Name = "public-route-table" }
}

# Formula:
# resource "aws_route_table_association" "LABEL" {
#   subnet_id = SUBNET_ID
#   route_table_id = ROUTE_TABLE_ID
# }
resource "aws_route_table_association" "example_public_a_assoc" {
  subnet_id      = aws_subnet.example_public_a.id
  route_table_id = aws_route_table.example_public_rt.id
}

resource "aws_route_table_association" "example_public_b_assoc" {
  subnet_id      = aws_subnet.example_public_b.id
  route_table_id = aws_route_table.example_public_rt.id
}

# Formula:
# resource "aws_eip" "LABEL" { domain = "vpc" }
resource "aws_eip" "example_nat_eip" {
  domain = "vpc"
  tags   = { Name = "practice-nat-eip" }
}

# Formula:
# resource "aws_nat_gateway" "LABEL" {
#   allocation_id = EIP_ALLOCATION_ID
#   subnet_id     = PUBLIC_SUBNET_ID
# }
resource "aws_nat_gateway" "example_nat" {
  allocation_id = aws_eip.example_nat_eip.id
  subnet_id     = aws_subnet.example_public_a.id
  depends_on    = [aws_internet_gateway.example_igw]
}

# Formula:
# resource "aws_network_acl" "LABEL" { vpc_id = VPC_ID }
resource "aws_network_acl" "example_nacl" {
  vpc_id = aws_vpc.example_vpc.id
  ingress {
    protocol   = "tcp"
    rule_no    = 100
    action     = "allow"
    cidr_block = "10.20.0.0/16"
    from_port  = 443
    to_port    = 443
  }
  egress {
    protocol   = "-1"
    rule_no    = 100
    action     = "allow"
    cidr_block = "0.0.0.0/0"
    from_port  = 0
    to_port    = 0
  }
  tags = { Name = "practice-nacl" }
}

# Formula:
# resource "aws_security_group" "LABEL" {
#   name = "NAME"; description = "DESCRIPTION"; vpc_id = VPC_ID
#   ingress { from_port = PORT; to_port = PORT; protocol = "tcp"; cidr_blocks = [] }
#   egress  { from_port = 0; to_port = 0; protocol = "-1"; cidr_blocks = [] }
# }
resource "aws_security_group" "example_web_sg" {
  name        = "practice-web-sg"
  description = "Allow HTTP and HTTPS inbound"
  vpc_id      = aws_vpc.example_vpc.id

  ingress {
    description = "HTTP"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  ingress {
    description = "HTTPS"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
  tags = { Name = "practice-web-sg" }
}

# Formula:
# resource "aws_vpc_endpoint" "LABEL" {
#   vpc_id = VPC_ID; service_name = "com.amazonaws.REGION.SERVICE"
#   vpc_endpoint_type = "Gateway" or "Interface"
# }
resource "aws_vpc_endpoint" "example_s3_endpoint" {
  vpc_id            = aws_vpc.example_vpc.id
  service_name      = "com.amazonaws.ap-south-1.s3"
  vpc_endpoint_type = "Gateway"
  route_table_ids   = [aws_route_table.example_public_rt.id]
  tags              = { Name = "practice-s3-endpoint" }
}

# Formula:
# resource "aws_vpc_peering_connection" "LABEL" {
#   vpc_id = REQUESTER_VPC_ID; peer_vpc_id = ACCEPTER_VPC_ID
#   auto_accept = true
# }
# Example intentionally omitted: requires a second existing VPC and routing
# on both sides. Use aws_vpc_peering_connection_options and routes as needed.

###############################################################################
# 03. LOAD BALANCING — ALB/NLB, TARGET GROUP, LISTENER, LISTENER RULE
###############################################################################

# Formula:
# resource "aws_lb" "LABEL" {
#   name = "NAME"; internal = false
#   load_balancer_type = "application" | "network" | "gateway"
#   security_groups = [SG_IDS]; subnets = [SUBNET_IDS]
# }
resource "aws_lb" "example_alb" {
  name               = "practice-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.example_web_sg.id]
  subnets            = [aws_subnet.example_public_a.id, aws_subnet.example_public_b.id]
  tags               = { Name = "practice-alb" }
}

# Formula:
# resource "aws_lb_target_group" "LABEL" {
#   name = "NAME"; port = PORT; protocol = "HTTP"; vpc_id = VPC_ID
#   target_type = "instance" | "ip" | "lambda" | "alb"
#   health_check { path = "/"; matcher = "200" }
# }
resource "aws_lb_target_group" "example_tg" {
  name        = "practice-targets"
  port        = 80
  protocol    = "HTTP"
  vpc_id      = aws_vpc.example_vpc.id
  target_type = "instance"

  health_check {
    enabled             = true
    path                = "/"
    protocol            = "HTTP"
    matcher             = "200-399"
    interval            = 30
    healthy_threshold   = 2
    unhealthy_threshold = 3
  }
}

# Formula:
# resource "aws_lb_target_group_attachment" "LABEL" {
#   target_group_arn = TG_ARN; target_id = INSTANCE_ID; port = PORT
# }
# Example: requires an existing EC2 instance ID.
resource "aws_lb_target_group_attachment" "example_tg_attachment" {
  target_group_arn = aws_lb_target_group.example_tg.arn
  target_id        = "i-0123456789abcdef0" # Replace with existing instance ID
  port             = 80
}

# Formula:
# resource "aws_lb_listener" "LABEL" {
#   load_balancer_arn = LB_ARN; port = PORT; protocol = "HTTP"
#   default_action { type = "forward"; target_group_arn = TG_ARN }
# }
resource "aws_lb_listener" "example_http_listener" {
  load_balancer_arn = aws_lb.example_alb.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.example_tg.arn
  }
}

# Formula:
# resource "aws_lb_listener_rule" "LABEL" {
#   listener_arn = LISTENER_ARN; priority = NUMBER
#   action { type = "forward"; target_group_arn = TG_ARN }
#   condition { path_pattern { values = ["/path/*"] } }
# }
resource "aws_lb_listener_rule" "example_path_rule" {
  listener_arn = aws_lb_listener.example_http_listener.arn
  priority     = 100

  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.example_tg.arn
  }
  condition {
    path_pattern {
      values = ["/app/*"]
    }
  }
}

# NLB formula is the same aws_lb resource with load_balancer_type = "network".
# For NLB, use appropriate subnets, target group protocol and health checks.
# Gateway Load Balancer uses load_balancer_type = "gateway".

###############################################################################
# 04. STORAGE — S3, EBS, EFS, FSx, BACKUP
###############################################################################

# Formula:
# resource "aws_s3_bucket" "LABEL" { bucket = "GLOBALLY_UNIQUE_BUCKET_NAME" }
resource "aws_s3_bucket" "example_bucket" {
  bucket = "replace-with-globally-unique-bucket-name-12345"
  tags   = { Name = "practice-bucket" }
}

# Formula:
# resource "aws_s3_bucket_versioning" "LABEL" {
#   bucket = BUCKET_ID
#   versioning_configuration { status = "Enabled" }
# }
resource "aws_s3_bucket_versioning" "example_versioning" {
  bucket = aws_s3_bucket.example_bucket.id
  versioning_configuration {
    status = "Enabled"
  }
}

# Formula:
# resource "aws_s3_bucket_server_side_encryption_configuration" "LABEL" {
#   bucket = BUCKET_ID
#   rule { apply_server_side_encryption_by_default { sse_algorithm = "AES256" } }
# }
resource "aws_s3_bucket_server_side_encryption_configuration" "example_encryption" {
  bucket = aws_s3_bucket.example_bucket.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# Formula:
# resource "aws_s3_bucket_public_access_block" "LABEL" {
#   bucket = BUCKET_ID
#   block_public_acls = true; block_public_policy = true
#   ignore_public_acls = true; restrict_public_buckets = true
# }
resource "aws_s3_bucket_public_access_block" "example_public_block" {
  bucket                  = aws_s3_bucket.example_bucket.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Formula:
# resource "aws_ebs_volume" "LABEL" {
#   availability_zone = "AZ"; size = SIZE_GIB; type = "gp3"
# }
resource "aws_ebs_volume" "example_ebs" {
  availability_zone = "ap-south-1a"
  size              = 10
  type              = "gp3"
  encrypted         = true
  tags              = { Name = "practice-ebs" }
}

# Formula:
# resource "aws_efs_file_system" "LABEL" { creation_token = "TOKEN"; encrypted = true }
resource "aws_efs_file_system" "example_efs" {
  creation_token = "practice-efs"
  encrypted      = true
  tags           = { Name = "practice-efs" }
}

# Formula:
# resource "aws_efs_mount_target" "LABEL" {
#   file_system_id = EFS_ID; subnet_id = SUBNET_ID; security_groups = [SG_ID]
# }
# Requires an EFS-compatible security group allowing NFS (TCP/2049).
resource "aws_efs_mount_target" "example_efs_mount" {
  file_system_id  = aws_efs_file_system.example_efs.id
  subnet_id       = aws_subnet.example_public_a.id
  security_groups = [aws_security_group.example_web_sg.id] # Configure NFS ingress
}

###############################################################################
# 05. IAM & SECURITY — ROLE, POLICY, ATTACHMENT, INSTANCE PROFILE, KMS, SECRET
###############################################################################

# Formula:
# resource "aws_iam_role" "LABEL" {
#   name = "ROLE_NAME"; assume_role_policy = jsonencode({...})
# }
resource "aws_iam_role" "example_ec2_role" {
  name = "practice-ec2-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

# Formula:
# resource "aws_iam_policy" "LABEL" {
#   name = "POLICY_NAME"; policy = jsonencode({...})
# }
resource "aws_iam_policy" "example_s3_read_policy" {
  name = "practice-s3-read-policy"
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["s3:ListBucket", "s3:GetObject"]
      Resource = ["arn:aws:s3:::example-bucket", "arn:aws:s3:::example-bucket/*"]
    }]
  })
}

# Formula:
# resource "aws_iam_role_policy_attachment" "LABEL" {
#   role = ROLE_NAME; policy_arn = POLICY_ARN
# }
resource "aws_iam_role_policy_attachment" "example_role_policy" {
  role       = aws_iam_role.example_ec2_role.name
  policy_arn = aws_iam_policy.example_s3_read_policy.arn
}

# Formula:
# resource "aws_iam_instance_profile" "LABEL" { name = "PROFILE"; role = ROLE_NAME }
resource "aws_iam_instance_profile" "example_profile" {
  name = "practice-instance-profile"
  role = aws_iam_role.example_ec2_role.name
}

# Formula:
# resource "aws_kms_key" "LABEL" { description = "DESCRIPTION"; enable_key_rotation = true }
resource "aws_kms_key" "example_kms" {
  description         = "Practice KMS key"
  enable_key_rotation = true
  tags                = { Name = "practice-kms" }
}

# Formula:
# resource "aws_secretsmanager_secret" "LABEL" { name = "SECRET_NAME" }
resource "aws_secretsmanager_secret" "example_secret" {
  name                    = "practice/application-secret"
  recovery_window_in_days = 7
}

# Formula:
# resource "aws_secretsmanager_secret_version" "LABEL" {
#   secret_id = SECRET_ID; secret_string = "SECRET_VALUE"
# }
# Do not put real secrets in source control or plain-text .tf files.
resource "aws_secretsmanager_secret_version" "example_secret_value" {
  secret_id     = aws_secretsmanager_secret.example_secret.id
  secret_string = jsonencode({ username = "example-user", password = "REPLACE_ME" })
}

###############################################################################
# 06. CONTAINERS — ECR, ECS CLUSTER, TASK DEFINITION, SERVICE
###############################################################################

# Formula:
# resource "aws_ecr_repository" "LABEL" { name = "REPOSITORY"; image_tag_mutability = "MUTABLE" }
resource "aws_ecr_repository" "example_ecr" {
  name                 = "practice-repository"
  image_tag_mutability = "IMMUTABLE"
  image_scanning_configuration {
    scan_on_push = true
  }
  tags = { Name = "practice-ecr" }
}

# Formula:
# resource "aws_ecs_cluster" "LABEL" { name = "CLUSTER_NAME" }
resource "aws_ecs_cluster" "example_ecs_cluster" {
  name = "practice-ecs-cluster"
}

# Formula:
# resource "aws_ecs_task_definition" "LABEL" {
#   family = "FAMILY"; requires_compatibilities = ["FARGATE"]
#   network_mode = "awsvpc"; cpu = "256"; memory = "512"
#   execution_role_arn = ROLE_ARN; container_definitions = jsonencode([...])
# }
resource "aws_ecs_task_definition" "example_task" {
  family                   = "practice-task"
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = "256"
  memory                   = "512"
  execution_role_arn       = "arn:aws:iam::123456789012:role/ecsTaskExecutionRole" # Replace

  container_definitions = jsonencode([{
    name      = "web"
    image     = "public.ecr.aws/nginx/nginx:latest"
    essential = true
    portMappings = [{
      containerPort = 80
      hostPort      = 80
      protocol      = "tcp"
    }]
  }])
}

# Formula:
# resource "aws_ecs_service" "LABEL" {
#   name = "SERVICE"; cluster = CLUSTER_ARN; task_definition = TASK_ARN
#   desired_count = 1; launch_type = "FARGATE"
#   network_configuration { subnets = []; security_groups = []; assign_public_ip = true }
# }
# Requires task execution role, valid task definition and suitable network setup.

###############################################################################
# 07. SERVERLESS — LAMBDA, API GATEWAY, EVENTBRIDGE, STEP FUNCTIONS
###############################################################################

# Formula:
# resource "aws_lambda_function" "LABEL" {
#   function_name = "NAME"; role = ROLE_ARN; handler = "index.handler"
#   runtime = "python3.12"; filename = "lambda.zip"
# }
# Requires a real deployment ZIP file and Lambda execution role.
resource "aws_lambda_function" "example_lambda" {
  function_name = "practice-lambda"
  role          = "arn:aws:iam::123456789012:role/practice-lambda-role" # Replace
  handler       = "index.handler"
  runtime       = "python3.12"
  filename      = "lambda.zip" # Create this deployment package first
  timeout       = 10
  memory_size   = 128
}

# Formula:
# resource "aws_apigatewayv2_api" "LABEL" {
#   name = "API_NAME"; protocol_type = "HTTP"
# }
resource "aws_apigatewayv2_api" "example_http_api" {
  name          = "practice-http-api"
  protocol_type = "HTTP"
}

# Formula:
# resource "aws_apigatewayv2_stage" "LABEL" {
#   api_id = API_ID; name = "$default"; auto_deploy = true
# }
resource "aws_apigatewayv2_stage" "example_api_stage" {
  api_id      = aws_apigatewayv2_api.example_http_api.id
  name        = "$default"
  auto_deploy = true
}

# Formula:
# resource "aws_cloudwatch_event_bus" "LABEL" { name = "BUS_NAME" }
resource "aws_cloudwatch_event_bus" "example_event_bus" {
  name = "practice-event-bus"
}

# Formula:
# resource "aws_sfn_state_machine" "LABEL" {
#   name = "STATE_MACHINE"; role_arn = ROLE_ARN; definition = jsonencode({...})
# }
# Requires an IAM role trusted by states.amazonaws.com.
resource "aws_sfn_state_machine" "example_state_machine" {
  name     = "practice-state-machine"
  role_arn = "arn:aws:iam::123456789012:role/practice-stepfunctions-role" # Replace
  definition = jsonencode({
    Comment = "Minimal example workflow"
    StartAt = "Pass"
    States = {
      Pass = { Type = "Pass", End = true }
    }
  })
}

###############################################################################
# 08. DATABASES — RDS, SUBNET GROUP, PARAMETER GROUP, DYNAMODB, ELASTICACHE
###############################################################################

# Formula:
# resource "aws_db_subnet_group" "LABEL" {
#   name = "NAME"; subnet_ids = [SUBNET_IDS]
# }
resource "aws_db_subnet_group" "example_db_subnets" {
  name       = "practice-db-subnets"
  subnet_ids = [aws_subnet.example_public_a.id, aws_subnet.example_public_b.id]
}

# Formula:
# resource "aws_db_instance" "LABEL" {
#   identifier = "DB_NAME"; engine = "mysql"; instance_class = "db.t3.micro"
#   allocated_storage = 20; username = "USER"; password = "PASSWORD"
#   db_subnet_group_name = DB_SUBNET_GROUP; skip_final_snapshot = true
# }
# For production use private DB subnets, secret-managed credentials, backups,
# encryption, monitoring and deletion protection. This is a learning example.
resource "aws_db_instance" "example_rds" {
  identifier              = "practice-mysql-db"
  engine                  = "mysql"
  engine_version          = "8.0"
  instance_class          = "db.t3.micro"
  allocated_storage       = 20
  storage_type            = "gp3"
  username                = "dbadmin"
  password                = "REPLACE_WITH_SECRET"
  db_subnet_group_name    = aws_db_subnet_group.example_db_subnets.name
  vpc_security_group_ids  = [aws_security_group.example_web_sg.id]
  publicly_accessible     = false
  backup_retention_period = 1
  skip_final_snapshot     = true
}

# Formula:
# resource "aws_dynamodb_table" "LABEL" {
#   name = "TABLE"; billing_mode = "PAY_PER_REQUEST"; hash_key = "id"
#   attribute { name = "id"; type = "S" }
# }
resource "aws_dynamodb_table" "example_dynamodb" {
  name         = "practice-dynamodb"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "id"

  attribute {
    name = "id"
    type = "S"
  }

  tags = { Name = "practice-dynamodb" }
}

# Formula:
# resource "aws_elasticache_subnet_group" "LABEL" {
#   name = "NAME"; subnet_ids = [SUBNET_IDS]
# }
resource "aws_elasticache_subnet_group" "example_cache_subnets" {
  name       = "practice-cache-subnets"
  subnet_ids = [aws_subnet.example_public_a.id, aws_subnet.example_public_b.id]
}

###############################################################################
# 09. MESSAGING — SQS, SNS, SUBSCRIPTION, QUEUE POLICY
###############################################################################

# Formula:
# resource "aws_sqs_queue" "LABEL" {
#   name = "QUEUE_NAME"; visibility_timeout_seconds = 30
#   message_retention_seconds = 345600
# }
resource "aws_sqs_queue" "example_queue" {
  name                       = "practice-queue"
  visibility_timeout_seconds = 30
  message_retention_seconds  = 345600
}

# Formula:
# resource "aws_sns_topic" "LABEL" { name = "TOPIC_NAME" }
resource "aws_sns_topic" "example_topic" {
  name = "practice-topic"
}

# Formula:
# resource "aws_sns_topic_subscription" "LABEL" {
#   topic_arn = TOPIC_ARN; protocol = "email"; endpoint = "EMAIL_ADDRESS"
# }
resource "aws_sns_topic_subscription" "example_email_subscription" {
  topic_arn = aws_sns_topic.example_topic.arn
  protocol  = "email"
  endpoint  = "replace-with-your-email@example.com"
}

###############################################################################
# 10. MONITORING & AUDIT — CLOUDWATCH LOGS, METRIC ALARM, CLOUDTRAIL
###############################################################################

# Formula:
# resource "aws_cloudwatch_log_group" "LABEL" {
#   name = "LOG_GROUP"; retention_in_days = DAYS
# }
resource "aws_cloudwatch_log_group" "example_log_group" {
  name              = "/practice/application"
  retention_in_days = 14
}

# Formula:
# resource "aws_cloudwatch_metric_alarm" "LABEL" {
#   alarm_name = "NAME"; comparison_operator = "GreaterThanThreshold"
#   evaluation_periods = 2; metric_name = "CPUUtilization"
#   namespace = "AWS/EC2"; period = 300; statistic = "Average"
#   threshold = 80; dimensions = { InstanceId = "INSTANCE_ID" }
# }
resource "aws_cloudwatch_metric_alarm" "example_cpu_alarm" {
  alarm_name          = "practice-high-cpu"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = 300
  statistic           = "Average"
  threshold           = 80
  dimensions          = { InstanceId = "i-0123456789abcdef0" } # Replace
}

# Formula:
# resource "aws_cloudtrail" "LABEL" {
#   name = "TRAIL"; s3_bucket_name = BUCKET_NAME
#   include_global_service_events = true; is_multi_region_trail = true
# }
# Requires an appropriately configured S3 bucket policy for CloudTrail.
resource "aws_cloudtrail" "example_trail" {
  name                          = "practice-trail"
  s3_bucket_name                = "replace-with-cloudtrail-destination-bucket"
  include_global_service_events = true
  is_multi_region_trail         = true
  enable_logging                = true
}

###############################################################################
# 11. DNS & CDN — ROUTE 53, RECORD, CLOUDFRONT
###############################################################################

# Formula:
# resource "aws_route53_zone" "LABEL" { name = "DOMAIN_NAME" }
resource "aws_route53_zone" "example_zone" {
  name = "example.com" # Use a domain you own
}

# Formula:
# resource "aws_route53_record" "LABEL" {
#   zone_id = ZONE_ID; name = "HOST"; type = "A"; ttl = 300
#   records = ["IP_ADDRESS"]
# }
resource "aws_route53_record" "example_record" {
  zone_id = aws_route53_zone.example_zone.zone_id
  name    = "app.example.com"
  type    = "A"
  ttl     = 300
  records = ["203.0.113.10"] # Documentation-only IP; replace
}

# Formula:
# resource "aws_cloudfront_distribution" "LABEL" {
#   enabled = true
#   origin { domain_name = "ORIGIN_DOMAIN"; origin_id = "ORIGIN_ID" }
#   default_cache_behavior { target_origin_id = "ORIGIN_ID"; viewer_protocol_policy = "redirect-to-https"; ... }
#   restrictions { geo_restriction { restriction_type = "none" } }
#   viewer_certificate { cloudfront_default_certificate = true }
# }
# CloudFront requires a full origin/cache behavior configuration; consult the
# resource docs for S3 OAC, custom origins, certificates and policies.

###############################################################################
# 12. DEVELOPER TOOLS — CODEBUILD, CODEPIPELINE, CODEDEPLOY, CODEARTIFACT
###############################################################################

# Formula:
# resource "aws_codebuild_project" "LABEL" {
#   name = "PROJECT"; service_role = ROLE_ARN
#   artifacts { type = "NO_ARTIFACTS" }
#   environment { compute_type = "BUILD_GENERAL1_SMALL"; image = "BUILD_IMAGE"; type = "LINUX_CONTAINER" }
#   source { type = "GITHUB"; location = "REPOSITORY_URL" }
# }
# A working CodeBuild project also needs a valid IAM service role and source.
resource "aws_codeartifact_domain" "example_domain" {
  domain = "practice-domain"
}

# Formula:
# resource "aws_codeartifact_repository" "LABEL" {
#   repository = "REPOSITORY"; domain = DOMAIN_NAME
# }
resource "aws_codeartifact_repository" "example_artifact_repo" {
  repository = "practice-repository"
  domain     = aws_codeartifact_domain.example_domain.domain
}

###############################################################################
# 13. ENCRYPTION CERTIFICATES & WEB SECURITY — ACM, WAF
###############################################################################

# Formula:
# resource "aws_acm_certificate" "LABEL" {
#   domain_name = "DOMAIN"; validation_method = "DNS"
# }
# Requires a domain you control and DNS validation records.
resource "aws_acm_certificate" "example_certificate" {
  domain_name       = "example.com"
  validation_method = "DNS"
  lifecycle {
    create_before_destroy = true
  }
}

# Formula:
# resource "aws_wafv2_web_acl" "LABEL" {
#   name = "NAME"; scope = "REGIONAL" or "CLOUDFRONT"
#   default_action { allow {} }
#   visibility_config { cloudwatch_metrics_enabled = true; metric_name = "NAME"; sampled_requests_enabled = true }
# }
resource "aws_wafv2_web_acl" "example_waf" {
  name  = "practice-web-acl"
  scope = "REGIONAL"

  default_action {
    allow {}
  }

  visibility_config {
    cloudwatch_metrics_enabled = true
    metric_name                = "practice-waf"
    sampled_requests_enabled   = true
  }
}

###############################################################################
# 14. BACKUP & SYSTEMS MANAGEMENT
###############################################################################

# Formula:
# resource "aws_backup_vault" "LABEL" { name = "VAULT_NAME" }
resource "aws_backup_vault" "example_backup_vault" {
  name = "practice-backup-vault"
}

# Formula:
# resource "aws_ssm_parameter" "LABEL" {
#   name = "PARAMETER_NAME"; type = "String"; value = "VALUE"
# }
resource "aws_ssm_parameter" "example_parameter" {
  name  = "/practice/app/environment"
  type  = "String"
  value = "dev"
}

###############################################################################
# 15. OUTPUTS — EXAMPLES OF READING RESOURCE ATTRIBUTES
###############################################################################

output "vpc_id" {
  value = aws_vpc.example_vpc.id
}

output "public_subnet_a_id" {
  value = aws_subnet.example_public_a.id
}

output "alb_dns_name" {
  value = aws_lb.example_alb.dns_name
}

output "s3_bucket_name" {
  value = aws_s3_bucket.example_bucket.bucket
}

###############################################################################
# 16. OTHER AWS SERVICES / RESOURCE FAMILIES TO LOOK UP IN THE PROVIDER
#
# This file is a handy starter reference, NOT an exhaustive 1,700+ resource
# export. The AWS provider also contains many resource families not expanded
# here, including (non-exhaustive):
#
# AppConfig, AppFlow, AppIntegrations, AppMesh, AppRunner, AppSync,
# Athena, Audit Manager, Auto Scaling policies/schedules/lifecycle hooks,
# Batch, Bedrock, Budgets, Chime, Clean Rooms, CloudFormation, CloudFront
# functions/origin access controls/policies, CloudHSM, Cloud Map,
# CloudWatch dashboards/composite alarms/log metric filters/subscriptions,
# Cognito, Comprehend, Config, Connect, Control Tower, DataSync, DAX,
# Detective, Device Farm, Directory Service, DMS, DocumentDB, DS,
# EKS addons/node groups/identity providers, Elastic Beanstalk, Elastic
# Transcoder, Elasticsearch/OpenSearch, EMR, FSx, GameLift, Global
# Accelerator, Glue, GuardDuty, Inspector, IoT, Kendra, Keyspaces,
# Lake Formation, Lex, License Manager, Macie, Managed Grafana,
# Managed Prometheus, MemoryDB, MSK, MQ, Neptune, Network Firewall,
# Organizations, Pinpoint, Private CA, QLDB, RAM, Redshift, Rekognition,
# Resilience Hub, Resource Explorer, SageMaker, Scheduler, Security Hub,
# Service Catalog, Service Discovery, SES, Shield, Signer, Transfer Family,
# Verified Permissions, WorkSpaces, X-Ray and many service-specific
# sub-resources.
#
# For each family, the exact Terraform resource type and every argument must
# be taken from the installed provider schema / versioned Registry docs.
###############################################################################

###############################################################################
# 17. HOW TO GET THE EXACT COMPLETE ARGUMENT SCHEMA FOR YOUR INSTALLED VERSION
#
# Run from this project directory:
#
#   terraform init
#   terraform providers schema -json > aws-provider-schema.json
#
# This exports every resource schema exposed by the installed AWS provider,
# including required/optional/computed attributes and nested block schemas.
# It does NOT generate complete working examples automatically.
#
# Handy commands:
#   terraform fmt
#   terraform validate
#   terraform plan
#
# .gitignore suggestions:
#   .terraform/
#   *.tfstate
#   *.tfstate.*
#   *.tfvars
#   *.tfvars.json
#   *.tfplan
#   crash.log
#
# Keep .terraform.lock.hcl committed. Do not commit real secrets or state files.
###############################################################################

###############################################################################
# AWS TERRAFORM HANDY REFERENCE — formula_part2.tf
#
# SUPPLEMENT to formula.tf
# Contains additional AWS service/resource examples not expanded in Part 1.
#
# This is a REFERENCE collection, not one deployable stack.
# Blocks are independent examples. Replace placeholders and satisfy service
# prerequisites before applying. Do not uncomment/apply every block together.
#
# Provider: HashiCorp AWS provider v6.x (verify exact arguments for your pin).
# Universal formula:
# resource "aws_RESOURCE_TYPE" "LOCAL_LABEL" {
#   argument = value
# }
###############################################################################

###############################################################################
# 01. AUTO SCALING — POLICY, SCHEDULED ACTION, ATTACHMENT
###############################################################################

# Formula:
# resource "aws_autoscaling_policy" "LABEL" {
#   name = "POLICY_NAME"; autoscaling_group_name = ASG_NAME
#   policy_type = "TargetTrackingScaling"
#   target_tracking_configuration { predefined_metric_specification { ... }
#     target_value = NUMBER }
# }
resource "aws_autoscaling_policy" "example_cpu_target" {
  name                   = "practice-cpu-target"
  autoscaling_group_name = "replace-with-existing-asg-name"
  policy_type            = "TargetTrackingScaling"

  target_tracking_configuration {
    predefined_metric_specification {
      predefined_metric_type = "ASGAverageCPUUtilization"
    }
    target_value = 50
  }
}

# Formula:
# resource "aws_autoscaling_schedule" "LABEL" {
#   scheduled_action_name = "NAME"; autoscaling_group_name = ASG_NAME
#   min_size = NUMBER; max_size = NUMBER; desired_capacity = NUMBER
#   recurrence = "CRON"
# }
resource "aws_autoscaling_schedule" "example_scale_out" {
  scheduled_action_name  = "practice-scale-out"
  autoscaling_group_name = "replace-with-existing-asg-name"
  min_size               = 1
  max_size               = 4
  desired_capacity       = 2
  recurrence             = "0 8 * * MON-FRI"
}

###############################################################################
# 02. CONTAINERS — EKS CLUSTER, NODE GROUP, ADDON
###############################################################################

# Formula:
# resource "aws_eks_cluster" "LABEL" {
#   name = "CLUSTER_NAME"; role_arn = ROLE_ARN
#   vpc_config { subnet_ids = [SUBNET_IDS] }
# }
# Requires an EKS cluster IAM role and private/public subnets in at least
# two Availability Zones, plus suitable IAM permissions.
resource "aws_eks_cluster" "example_eks" {
  name     = "practice-eks"
  role_arn = "arn:aws:iam::123456789012:role/replace-eks-cluster-role"

  vpc_config {
    subnet_ids = [
      "subnet-0123456789abcdef0",
      "subnet-0123456789abcdef1"
    ]
    endpoint_private_access = true
    endpoint_public_access  = true
  }

  version = "1.31"
}

# Formula:
# resource "aws_eks_node_group" "LABEL" {
#   cluster_name = CLUSTER_NAME; node_group_name = NAME; node_role_arn = ROLE_ARN
#   subnet_ids = [SUBNET_IDS]
#   scaling_config { desired_size = N; max_size = N; min_size = N }
#   instance_types = ["INSTANCE_TYPE"]
# }
resource "aws_eks_node_group" "example_nodes" {
  cluster_name    = aws_eks_cluster.example_eks.name
  node_group_name = "practice-workers"
  node_role_arn   = "arn:aws:iam::123456789012:role/replace-eks-node-role"
  subnet_ids      = ["subnet-0123456789abcdef0", "subnet-0123456789abcdef1"]
  instance_types  = ["t3.medium"]

  scaling_config {
    desired_size = 2
    max_size     = 3
    min_size     = 1
  }
}

# Formula:
# resource "aws_eks_addon" "LABEL" {
#   cluster_name = CLUSTER_NAME; addon_name = "vpc-cni"
# }
resource "aws_eks_addon" "example_vpc_cni" {
  cluster_name = aws_eks_cluster.example_eks.name
  addon_name   = "vpc-cni"
}

###############################################################################
# 03. APP RUNNER
###############################################################################

# Formula:
# resource "aws_apprunner_service" "LABEL" {
#   service_name = "SERVICE"
#   source_configuration { image_repository { image_identifier = "IMAGE"
#     image_repository_type = "ECR_PUBLIC"
#     image_configuration { port = "8080" } } }
# }
resource "aws_apprunner_service" "example_app" {
  service_name = "practice-apprunner"

  source_configuration {
    auto_deployments_enabled = false

    image_repository {
      image_identifier      = "public.ecr.aws/nginx/nginx:latest"
      image_repository_type = "ECR_PUBLIC"

      image_configuration {
        port = "80"
      }
    }
  }
}

###############################################################################
# 04. BATCH
###############################################################################

# Formula:
# resource "aws_batch_compute_environment" "LABEL" {
#   compute_environment_name = NAME; type = "MANAGED"; state = "ENABLED"
#   compute_resources { type = "FARGATE"; max_vcpus = NUMBER
#     subnets = [SUBNET_IDS]; security_group_ids = [SG_IDS] }
#   service_role = BATCH_SERVICE_ROLE_ARN
# }
# Batch service role and network resources must already exist.
resource "aws_batch_compute_environment" "example_batch_compute" {
  compute_environment_name = "practice-batch-compute"
  type                     = "MANAGED"
  state                    = "ENABLED"

  compute_resources {
    type               = "FARGATE"
    max_vcpus          = 4
    subnets            = ["subnet-0123456789abcdef0"]
    security_group_ids = ["sg-0123456789abcdef0"]
  }

  service_role = "arn:aws:iam::123456789012:role/replace-batch-service-role"
}

# Formula:
# resource "aws_batch_job_queue" "LABEL" {
#   name = "QUEUE"; state = "ENABLED"; priority = NUMBER
#   compute_environment_order { order = 1; compute_environment = COMPUTE_ENV_ARN }
# }
resource "aws_batch_job_queue" "example_batch_queue" {
  name     = "practice-batch-queue"
  state    = "ENABLED"
  priority = 1

  compute_environment_order {
    order               = 1
    compute_environment = "arn:aws:batch:ap-south-1:123456789012:compute-environment/replace"
  }
}

###############################################################################
# 05. API GATEWAY — ROUTE, INTEGRATION, DEPLOYMENT, REST API
###############################################################################

# Formula:
# resource "aws_apigatewayv2_integration" "LABEL" {
#   api_id = API_ID; integration_type = "AWS_PROXY"
#   integration_uri = LAMBDA_ARN; payload_format_version = "2.0"
# }
resource "aws_apigatewayv2_integration" "example_lambda_integration" {
  api_id                 = "replace-with-http-api-id"
  integration_type       = "AWS_PROXY"
  integration_uri        = "arn:aws:lambda:ap-south-1:123456789012:function:replace-function"
  payload_format_version = "2.0"
}

# Formula:
# resource "aws_apigatewayv2_route" "LABEL" {
#   api_id = API_ID; route_key = "GET /path"
#   target = "integrations/INTEGRATION_ID"
# }
resource "aws_apigatewayv2_route" "example_get_route" {
  api_id    = "replace-with-http-api-id"
  route_key = "GET /hello"
  target    = "integrations/replace-with-integration-id"
}

# Formula:
# resource "aws_api_gateway_rest_api" "LABEL" {
#   name = "API_NAME"; description = "DESCRIPTION"
# }
resource "aws_api_gateway_rest_api" "example_rest_api" {
  name        = "practice-rest-api"
  description = "Example REST API"
  endpoint_configuration {
    types = ["REGIONAL"]
  }
}

###############################################################################
# 06. EVENTBRIDGE — RULE, TARGET, SCHEDULER
###############################################################################

# Formula:
# resource "aws_cloudwatch_event_rule" "LABEL" {
#   name = "RULE_NAME"; schedule_expression = "rate(5 minutes)"
# }
resource "aws_cloudwatch_event_rule" "example_every_five_minutes" {
  name                = "practice-every-five-minutes"
  description         = "Example scheduled EventBridge rule"
  schedule_expression = "rate(5 minutes)"
  state               = "ENABLED"
}

# Formula:
# resource "aws_cloudwatch_event_target" "LABEL" {
#   rule = RULE_NAME; arn = TARGET_ARN; target_id = "TARGET_ID"
# }
resource "aws_cloudwatch_event_target" "example_event_target" {
  rule      = "replace-with-existing-event-rule-name"
  target_id = "practice-target"
  arn       = "arn:aws:sqs:ap-south-1:123456789012:replace-queue"
}

# Formula:
# resource "aws_scheduler_schedule" "LABEL" {
#   name = "SCHEDULE"; schedule_expression = "cron(...)"
#   flexible_time_window { mode = "OFF" }
#   target { arn = TARGET_ARN; role_arn = ROLE_ARN }
# }
resource "aws_scheduler_schedule" "example_daily_schedule" {
  name                = "practice-daily-schedule"
  schedule_expression = "cron(0 9 * * ? *)"

  flexible_time_window {
    mode = "OFF"
  }

  target {
    arn      = "arn:aws:sqs:ap-south-1:123456789012:replace-queue"
    role_arn = "arn:aws:iam::123456789012:role/replace-scheduler-role"
  }
}

###############################################################################
# 07. KINESIS & DATA STREAMING
###############################################################################

# Formula:
# resource "aws_kinesis_stream" "LABEL" {
#   name = "STREAM"; shard_count = NUMBER
#   retention_period = HOURS
# }
resource "aws_kinesis_stream" "example_stream" {
  name             = "practice-stream"
  shard_count      = 1
  retention_period = 24
  stream_mode_details {
    stream_mode = "PROVISIONED"
  }
  tags = { Name = "practice-stream" }
}

# Formula:
# resource "aws_kinesis_firehose_delivery_stream" "LABEL" {
#   name = "STREAM"; destination = "extended_s3"
#   extended_s3_configuration { role_arn = ROLE_ARN; bucket_arn = BUCKET_ARN
#     prefix = "data/" }
# }
resource "aws_kinesis_firehose_delivery_stream" "example_firehose" {
  name        = "practice-firehose"
  destination = "extended_s3"

  extended_s3_configuration {
    role_arn   = "arn:aws:iam::123456789012:role/replace-firehose-role"
    bucket_arn = "arn:aws:s3:::replace-destination-bucket"
    prefix     = "incoming/"
  }
}

###############################################################################
# 08. ANALYTICS — GLUE, ATHENA, REDSHIFT
###############################################################################

# Formula:
# resource "aws_glue_catalog_database" "LABEL" {
#   name = "DATABASE_NAME"
# }
resource "aws_glue_catalog_database" "example_glue_db" {
  name = "practice_glue_db"
}

# Formula:
# resource "aws_glue_crawler" "LABEL" {
#   name = "CRAWLER"; role = ROLE_ARN; database_name = GLUE_DATABASE
#   s3_target { path = "s3://BUCKET/PREFIX" }
# }
resource "aws_glue_crawler" "example_crawler" {
  name          = "practice-crawler"
  role          = "arn:aws:iam::123456789012:role/replace-glue-role"
  database_name = aws_glue_catalog_database.example_glue_db.name

  s3_target {
    path = "s3://replace-data-bucket/source/"
  }
}

# Formula:
# resource "aws_athena_workgroup" "LABEL" {
#   name = "WORKGROUP"; state = "ENABLED"
#   configuration { result_configuration { output_location = "s3://BUCKET/PREFIX/" } }
# }
resource "aws_athena_workgroup" "example_athena" {
  name  = "practice-workgroup"
  state = "ENABLED"

  configuration {
    result_configuration {
      output_location = "s3://replace-athena-results-bucket/results/"
    }
  }
}

###############################################################################
# 09. DATA TRANSFER — DATA SYNC
###############################################################################

# Formula:
# resource "aws_datasync_location_s3" "LABEL" {
#   s3_bucket_arn = BUCKET_ARN; subdirectory = "/PREFIX"
#   s3_config { bucket_access_role_arn = ROLE_ARN }
# }
resource "aws_datasync_location_s3" "example_datasync_s3" {
  s3_bucket_arn = "arn:aws:s3:::replace-datasync-bucket"
  subdirectory  = "/transfer/"

  s3_config {
    bucket_access_role_arn = "arn:aws:iam::123456789012:role/replace-datasync-role"
  }
}

###############################################################################
# 10. REDSHIFT
###############################################################################

# Formula:
# resource "aws_redshift_subnet_group" "LABEL" {
#   name = "GROUP"; subnet_ids = [SUBNET_IDS]
# }
resource "aws_redshift_subnet_group" "example_redshift_subnets" {
  name       = "practice-redshift-subnets"
  subnet_ids = ["subnet-0123456789abcdef0", "subnet-0123456789abcdef1"]
}

# Formula:
# resource "aws_redshift_cluster" "LABEL" {
#   cluster_identifier = "IDENTIFIER"; database_name = "DATABASE"
#   master_username = "USER"; master_password = "PASSWORD"
#   node_type = "dc2.large"; cluster_type = "single-node"
# }
# Credentials must be managed securely; choose supported node types and
# networking settings appropriate to the account/region.
resource "aws_redshift_cluster" "example_redshift" {
  cluster_identifier  = "practice-redshift"
  database_name       = "practice"
  master_username     = "dbadmin"
  master_password     = "REPLACE_WITH_SECRET"
  node_type           = "dc2.large"
  cluster_type        = "single-node"
  skip_final_snapshot = true
}

###############################################################################
# 11. ELASTICACHE — REDIS/VALKEY REPLICATION GROUP
###############################################################################

# Formula:
# resource "aws_elasticache_replication_group" "LABEL" {
#   replication_group_id = "ID"; description = "DESCRIPTION"
#   engine = "redis"; node_type = "cache.t3.micro"
#   num_cache_clusters = 1; parameter_group_name = "default.redis7"
# }
# Requires a subnet group and security group allowing the cache port.
resource "aws_elasticache_replication_group" "example_redis" {
  replication_group_id = "practice-redis"
  description          = "Practice Redis replication group"
  engine               = "redis"
  node_type            = "cache.t3.micro"
  num_cache_clusters   = 1
  parameter_group_name = "default.redis7"
  port                 = 6379
  subnet_group_name    = "replace-with-existing-cache-subnet-group"
  security_group_ids   = ["sg-0123456789abcdef0"]
}

###############################################################################
# 12. COGNITO — USER POOL & CLIENT
###############################################################################

# Formula:
# resource "aws_cognito_user_pool" "LABEL" {
#   name = "POOL_NAME"
#   password_policy { minimum_length = NUMBER; require_lowercase = true; ... }
# }
resource "aws_cognito_user_pool" "example_user_pool" {
  name = "practice-user-pool"

  password_policy {
    minimum_length                   = 12
    require_lowercase                = true
    require_numbers                  = true
    require_symbols                  = true
    require_uppercase                = true
    temporary_password_validity_days = 7
  }

  auto_verified_attributes = ["email"]
}

# Formula:
# resource "aws_cognito_user_pool_client" "LABEL" {
#   name = "CLIENT"; user_pool_id = USER_POOL_ID
#   explicit_auth_flows = ["ALLOW_USER_SRP_AUTH", "ALLOW_REFRESH_TOKEN_AUTH"]
# }
resource "aws_cognito_user_pool_client" "example_user_pool_client" {
  name         = "practice-web-client"
  user_pool_id = aws_cognito_user_pool.example_user_pool.id

  explicit_auth_flows = [
    "ALLOW_USER_SRP_AUTH",
    "ALLOW_REFRESH_TOKEN_AUTH"
  ]

  prevent_user_existence_errors = "ENABLED"
}

###############################################################################
# 13. SES — EMAIL IDENTITY
###############################################################################

# Formula:
# resource "aws_ses_domain_identity" "LABEL" { domain = "DOMAIN_NAME" }
resource "aws_ses_domain_identity" "example_ses_domain" {
  domain = "example.com" # Must own/control this domain; publish verification DNS
}

# Formula:
# resource "aws_ses_email_identity" "LABEL" { email = "EMAIL_ADDRESS" }
resource "aws_ses_email_identity" "example_ses_email" {
  email = "sender@example.com" # Verify the address in SES
}

###############################################################################
# 14. GLOBAL ACCELERATOR
###############################################################################

# Formula:
# resource "aws_globalaccelerator_accelerator" "LABEL" {
#   name = "NAME"; enabled = true; ip_address_type = "IPV4"
# }
resource "aws_globalaccelerator_accelerator" "example_accelerator" {
  name            = "practice-global-accelerator"
  enabled         = true
  ip_address_type = "IPV4"
}

###############################################################################
# 15. ORGANIZATIONS — ORGANIZATIONAL UNIT
###############################################################################

# Formula:
# resource "aws_organizations_organizational_unit" "LABEL" {
#   name = "OU_NAME"; parent_id = ROOT_OR_PARENT_ID
# }
# Organizations must be enabled and the caller must have suitable permissions.
resource "aws_organizations_organizational_unit" "example_ou" {
  name      = "Practice"
  parent_id = "r-example" # Replace with actual root or parent OU ID
}

###############################################################################
# 16. CONFIG — CONFIGURATION RECORDER
###############################################################################

# Formula:
# resource "aws_config_configuration_recorder" "LABEL" {
#   name = "RECORDER"; role_arn = ROLE_ARN
#   recording_group { all_supported = true; include_global_resource_types = true }
# }
resource "aws_config_configuration_recorder" "example_config_recorder" {
  name     = "practice-recorder"
  role_arn = "arn:aws:iam::123456789012:role/replace-config-role"

  recording_group {
    all_supported                 = true
    include_global_resource_types = true
  }
}

###############################################################################
# 17. GUARD DUTY — DETECTOR
###############################################################################

# Formula:
# resource "aws_guardduty_detector" "LABEL" { enable = true }
resource "aws_guardduty_detector" "example_guardduty" {
  enable = true
}

###############################################################################
# 18. SECURITY HUB — ACCOUNT
###############################################################################

# Formula:
# resource "aws_securityhub_account" "LABEL" {}
# Enables Security Hub for the current account/region. Check prerequisites,
# delegated administrator and standards configuration for an organization.
resource "aws_securityhub_account" "example_securityhub" {}

###############################################################################
# 19. MACIE — ACCOUNT
###############################################################################

# Formula:
# resource "aws_macie2_account" "LABEL" { status = "ENABLED" }
resource "aws_macie2_account" "example_macie" {
  status = "ENABLED"
}

###############################################################################
# 20. NETWORK FIREWALL — FIREWALL POLICY
###############################################################################

# Formula:
# resource "aws_networkfirewall_firewall_policy" "LABEL" {
#   name = "POLICY"; firewall_policy {
#     stateless_default_actions = ["aws:pass"]
#     stateless_fragment_default_actions = ["aws:pass"]
#   }
# }
resource "aws_networkfirewall_firewall_policy" "example_firewall_policy" {
  name = "practice-firewall-policy"

  firewall_policy {
    stateless_default_actions          = ["aws:pass"]
    stateless_fragment_default_actions = ["aws:pass"]
  }
}

###############################################################################
# 21. RESOURCE SHARING — RAM
###############################################################################

# Formula:
# resource "aws_ram_resource_share" "LABEL" {
#   name = "SHARE_NAME"; allow_external_principals = false
# }
resource "aws_ram_resource_share" "example_ram_share" {
  name                      = "practice-resource-share"
  allow_external_principals = false
}

###############################################################################
# 22. SERVICE DISCOVERY — CLOUD MAP
###############################################################################

# Formula:
# resource "aws_service_discovery_private_dns_namespace" "LABEL" {
#   name = "NAMESPACE"; vpc = VPC_ID
# }
resource "aws_service_discovery_private_dns_namespace" "example_namespace" {
  name = "practice.local"
  vpc  = "vpc-0123456789abcdef0" # Replace with existing VPC ID
}

###############################################################################
# 23. APP CONFIG
###############################################################################

# Formula:
# resource "aws_appconfig_application" "LABEL" { name = "APPLICATION_NAME" }
resource "aws_appconfig_application" "example_appconfig_app" {
  name        = "practice-application"
  description = "Practice AppConfig application"
}

# Formula:
# resource "aws_appconfig_environment" "LABEL" {
#   name = "ENVIRONMENT"; application_id = APPLICATION_ID
# }
resource "aws_appconfig_environment" "example_appconfig_env" {
  name           = "development"
  application_id = aws_appconfig_application.example_appconfig_app.id
}

###############################################################################
# 24. BACKUP — PLAN & SELECTION
###############################################################################

# Formula:
# resource "aws_backup_plan" "LABEL" {
#   name = "PLAN"
#   rule { rule_name = "daily"; target_vault_name = VAULT_NAME
#     schedule = "cron(0 5 ? * * *)" }
# }
resource "aws_backup_plan" "example_backup_plan" {
  name = "practice-daily-backup"

  rule {
    rule_name         = "daily"
    target_vault_name = "replace-with-existing-backup-vault"
    schedule          = "cron(0 5 ? * * *)"
  }
}

###############################################################################
# 25. AMPLIFY
###############################################################################

# Formula:
# resource "aws_amplify_app" "LABEL" {
#   name = "APP_NAME"; repository = "GIT_REPOSITORY_URL"
#   access_token = "TOKEN" # Prefer secure variable/secret input
# }
resource "aws_amplify_app" "example_amplify" {
  name       = "practice-amplify-app"
  repository = "https://github.com/example/example-repository"
  # Configure OAuth access securely when using a private repository.
}

###############################################################################
# 26. X-RAY — GROUP
###############################################################################

# Formula:
# resource "aws_xray_group" "LABEL" {
#   group_name = "GROUP"; filter_expression = "service(\"example\")"
# }
resource "aws_xray_group" "example_xray_group" {
  group_name        = "practice-xray-group"
  filter_expression = "responsetime > 5"
}

###############################################################################
# 27. SSM — DOCUMENT
###############################################################################

# Formula:
# resource "aws_ssm_document" "LABEL" {
#   name = "DOCUMENT"; document_type = "Command"; content = jsonencode({...})
# }
resource "aws_ssm_document" "example_ssm_document" {
  name            = "practice-run-shell"
  document_type   = "Command"
  document_format = "JSON"

  content = jsonencode({
    schemaVersion = "2.2"
    description   = "Print a message"
    mainSteps = [{
      action = "aws:runShellScript"
      name   = "printMessage"
      inputs = {
        runCommand = ["echo Hello from Systems Manager"]
      }
    }]
  })
}

###############################################################################
# 28. SERVICE CATALOG — PORTFOLIO
###############################################################################

# Formula:
# resource "aws_servicecatalog_portfolio" "LABEL" {
#   name = "PORTFOLIO"; provider_name = "PROVIDER"
# }
resource "aws_servicecatalog_portfolio" "example_portfolio" {
  name          = "Practice Portfolio"
  provider_name = "Platform Team"
  description   = "Example Service Catalog portfolio"
}

###############################################################################
# 29. TRANSFER FAMILY — SERVER
###############################################################################

# Formula:
# resource "aws_transfer_server" "LABEL" {
#   identity_provider_type = "SERVICE_MANAGED"
#   protocols = ["SFTP"]; endpoint_type = "PUBLIC"
# }
resource "aws_transfer_server" "example_sftp" {
  identity_provider_type = "SERVICE_MANAGED"
  protocols              = ["SFTP"]
  endpoint_type          = "PUBLIC"
  tags                   = { Name = "practice-sftp" }
}

###############################################################################
# 30. WORKSPACES — WORKSPACE
###############################################################################

# Formula:
# resource "aws_workspaces_workspace" "LABEL" {
#   directory_id = DIRECTORY_ID; bundle_id = BUNDLE_ID
#   user_name = "USER"; workspace_properties { compute_type_name = "STANDARD" }
# }
# Requires an existing WorkSpaces directory and compatible bundle.
resource "aws_workspaces_workspace" "example_workspace" {
  directory_id = "d-1234567890" # Replace with existing directory ID
  bundle_id    = "wsb-12345678" # Replace with a valid bundle ID
  user_name    = "practice-user"

  workspace_properties {
    compute_type_name                         = "STANDARD"
    user_volume_size_gib                      = 50
    root_volume_size_gib                      = 80
    running_mode                              = "AUTO_STOP"
    running_mode_auto_stop_timeout_in_minutes = 60
  }
}

###############################################################################
# 31. ADDITIONAL AWS SERVICE FAMILIES NOT EXHAUSTIVELY EXPANDED
#
# This second file adds more examples, but it is NOT every resource in the
# AWS provider. More resource families include:
#
# Access Analyzer, Account, ACM Private CA, Amplify backend/environment,
# API Gateway v1/v2 authorizers/models/usage plans/domain mappings,
# App Mesh, AppStream 2.0, Application Signals, Audit Manager, Backup
# selections/vault locks, Bedrock agents/knowledge bases/guardrails/models,
# Budgets, Certificate Manager, Chatbot, Clean Rooms, CloudFormation stacks
# and stack sets, CloudFront distributions/functions/origin access controls,
# Cloud Map services/instances, CloudWatch metric filters/dashboards/
# composite alarms/log subscriptions, CodeBuild webhooks/reports,
# CodeDeploy applications/deployment groups, CodePipeline pipelines,
# CodeStar Connections, Comprehend, Connect, Control Tower, DMS endpoints/
# replication tasks, DocumentDB clusters/instances, DynamoDB indexes/streams/
# backups/global tables, EBS snapshots, EC2 placement groups/spot fleets/
# network interfaces/flow logs, ECR lifecycle policies, ECS capacity
# providers/task sets, EFS access points, EMR clusters/steps, ElastiCache
# clusters/users/user groups, Elasticsearch/OpenSearch domains/policies,
# EventBridge archives/replays/connections/API destinations, FSx file systems,
# GameLift, Glue jobs/triggers/connections/crawlers, GuardDuty findings/
# publishing destinations, Inspector, IoT things/policies/rules, Kendra,
# Keyspaces, Lake Formation, Lex, Lightsail, Macie custom data identifiers,
# Managed Grafana/Prometheus, MemoryDB, MSK clusters/configurations,
# MQ brokers, Neptune, Network Firewall rules/policies, OpenSearch Serverless,
# Organizations policies/accounts/delegation, Pinpoint, QLDB, RAM principals/
# associations, RDS proxies/cluster parameter groups/option groups,
# Redshift Serverless, Rekognition, Route 53 resolver/query logging/health
# checks, S3 access points/replication/lifecycle/notifications/object resources,
# SageMaker domains/endpoints/models/pipelines, Scheduler groups, Security Hub
# standards/insights, SES configuration sets/templates, Shield protections,
# Signer profiles, Step Functions activities/versions/aliases, Storage Gateway,
# Timestream, Verified Permissions, VPC Lattice, VPN, WAF rules/IP sets,
# WorkMail, X-Ray sampling rules, and many more.
#
# The provider schema is the authoritative inventory for the provider version
# installed in your project.
###############################################################################

###############################################################################
# 32. GET THE FULL RESOURCE + ARGUMENT INVENTORY FOR YOUR PROVIDER VERSION
#
# Run in the directory containing your Terraform configuration:
#
#   terraform init
#   terraform providers schema -json > aws-provider-schema.json
#
# The JSON contains resource schemas and their required/optional/computed
# attributes and nested blocks for the installed provider.
#
# Useful commands:
#   terraform fmt
#   terraform validate
#   terraform plan
#
# Keep .terraform.lock.hcl in Git. Never commit real passwords, access keys,
# private keys, secret tfvars, or Terraform state files.
###############################################################################
