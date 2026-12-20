output "target_group_arn" {
  description = "ARN of the target group created by this module"
  value       = aws_lb_target_group.this.arn
}

output "service_name" {
  description = "Name of the ECS service created by this module"
  value       = aws_ecs_service.this.name
}