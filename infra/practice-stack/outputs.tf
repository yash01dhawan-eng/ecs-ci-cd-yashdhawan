output "alb_dns_name" {
  description = "Public DNS name of the ALB"
  value       = aws_lb.main.dns_name
}

output "blue_test_command" {
  description = "Default traffic should serve blue Version 1"
  value       = "curl http://${aws_lb.main.dns_name}"
}

output "green_test_command" {
  description = "Header traffic should serve green Version 2"
  value       = "curl -H \"X-Test: green\" http://${aws_lb.main.dns_name}"
}