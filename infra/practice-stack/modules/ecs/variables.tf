variable "name" {
  description = "Service colour, blue or green"
  type        = string
}

variable "image" {
  description = "ECR image URI for this service"
  type        = string
}

variable "vpc_id" {
  description = "VPC where the target group is created"
  type        = string
}

variable "cluster_id" {
  description = "ECS cluster where the service runs"
  type        = string
}

variable "subnet_ids" {
  description = "Subnets where the task runs"
  type        = list(string)
}

variable "task_security_group_id" {
  description = "Security group attached to the task"
  type        = string
}

variable "execution_role_arn" {
  description = "Role used by ECS to pull the image and write logs"
  type        = string
}

variable "log_group_name" {
  description = "CloudWatch log group for the container"
  type        = string
}

variable "aws_region" {
  description = "Region where logs are sent"
  type        = string
}

variable "listener_arn" {
  description = "Listener that must exist before the service is created"
  type        = string
}

