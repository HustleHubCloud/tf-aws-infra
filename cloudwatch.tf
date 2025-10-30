resource "aws_cloudwatch_log_group" "webapp_logs" {
  name              = "csye6225-webapp"
  retention_in_days = 7

  tags = {
    Name        = "${local.resource_prefix}-webapp-logs"
    Environment = var.environment
  }
}

output "cloudwatch_log_group_name" {
  value       = aws_cloudwatch_log_group.webapp_logs.name
  description = "Name of the CloudWatch log group"
}