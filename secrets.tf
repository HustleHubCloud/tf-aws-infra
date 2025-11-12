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

output "db_password_secret_arn" {
  value       = aws_secretsmanager_secret.db_password.arn
  description = "ARN of the database password secret"
  sensitive   = true
}

output "db_password_secret_name" {
  value       = aws_secretsmanager_secret.db_password.name
  description = "Name of the database password secret"
}