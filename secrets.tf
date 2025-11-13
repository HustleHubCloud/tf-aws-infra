resource "aws_secretsmanager_secret" "db_password" {
  name                    = "${local.resource_prefix}-db-password"
  description             = "Database password for RDS instance"
  kms_key_id              = aws_kms_key.secrets.id
  recovery_window_in_days = 0

  tags = {
    Name        = "${local.resource_prefix}-db-password"
    Environment = var.environment
  }
}

resource "aws_secretsmanager_secret_version" "db_password" {
  secret_id     = aws_secretsmanager_secret.db_password.id
  secret_string = random_password.db_password.result
}

resource "aws_secretsmanager_secret" "sendgrid_api_key" {
  name                    = "${local.resource_prefix}-sendgrid-api-key"
  description             = "SendGrid API key for email service"
  kms_key_id              = aws_kms_key.secrets.id
  recovery_window_in_days = 7

  tags = {
    Name        = "${local.resource_prefix}-sendgrid-api-key"
    Environment = var.environment
  }
}

resource "aws_secretsmanager_secret_version" "sendgrid_api_key" {
  secret_id     = aws_secretsmanager_secret.sendgrid_api_key.id
  secret_string = var.sendgrid_api_key
}

output "db_password_secret_arn" {
  value       = aws_secretsmanager_secret.db_password.arn
  description = "ARN of the database password secret"
  sensitive   = true
}

output "db_password_secret_name" {
  value       = aws_secretsmanager_secret.db_password.name
  description = "Name of the database password secret"
}

output "sendgrid_secret_arn" {
  value       = aws_secretsmanager_secret.sendgrid_api_key.arn
  description = "ARN of SendGrid API Key secret"
  sensitive   = true
}

output "sendgrid_secret_name" {
  value       = aws_secretsmanager_secret.sendgrid_api_key.name
  description = "Name of SendGrid API Key secret"
}