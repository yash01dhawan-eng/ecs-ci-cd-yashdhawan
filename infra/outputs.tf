output "alb_dns_name" {
  value = aws_lb.main.dns_name
}

output "test_commands" {
  value = <<-EOT
    Public (blue, Version 1):
      curl http://${aws_lb.main.dns_name}

    Badge test (green, Version 2):
      curl -H "X-Test: green" http://${aws_lb.main.dns_name}

    Internal-name test (green, Version 2):
      curl -H "Host: green.internal.local" http://${aws_lb.main.dns_name}

    Private DNS proof: open http://green.internal.local in your home
    browser. It must NOT resolve.
  EOT
}
