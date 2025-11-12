resource "aws_sns_topic" "user_verification" {
  name = "${local.resource_prefix}-user-verification"

  tags = {
    Name        = "${local.resource_prefix}-user-verification"
    Environment = var.environment
  }
}

output "sns_topic_arn" {
  value       = aws_sns_topic.user_verification.arn
  description = "ARN of the SNS topic for user verification"
}