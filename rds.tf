# Database Security Group
resource "aws_security_group" "database" {
  name        = "${var.vpc_name}-${var.environment}-database-sg"
  description = "Allow MySQL access from application SG only"
  vpc_id      = aws_vpc.main.id

  ingress {
    description     = "Allow DB access from App SG"
    from_port       = var.db_port
    to_port         = var.db_port
    protocol        = "tcp"
    security_groups = [aws_security_group.application.id]
  }

  egress {
    description = "Allow all outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name        = "${var.vpc_name}-${var.environment}-database-sg"
    Environment = var.environment
  }
}

# DB Subnet group using private subnets
resource "aws_db_subnet_group" "main" {
  name       = "${var.vpc_name}-${var.environment}-db-subnet"
  subnet_ids = aws_subnet.private[*].id

  tags = {
    Name        = "${var.vpc_name}-${var.environment}-db-subnet"
    Environment = var.environment
  }
}

# Custom DB Parameter group
resource "aws_db_parameter_group" "main" {
  name        = "${var.vpc_name}-${var.environment}-db-params"
  family      = var.db_parameter_group_family
  description = "Custom DB parameter group"

  tags = {
    Name        = "${var.vpc_name}-${var.environment}-db-params"
    Environment = var.environment
  }

  lifecycle {
    create_before_destroy = true
  }
}

# Generate random password for RDS (alphanumeric only to avoid shell escaping issues)
resource "random_password" "db_password" {
  length  = 16
  special = false
  upper   = true
  lower   = true
  numeric = true
}

# RDS MySQL Instance
resource "aws_db_instance" "csye6225" {
  identifier             = "csye6225"
  engine                 = var.db_engine
  engine_version         = var.db_engine_version
  instance_class         = var.db_instance_class
  allocated_storage      = 20
  storage_type           = "gp3"
  storage_encrypted      = true
  
  db_name  = var.db_name
  username = var.db_master_username
  password = random_password.db_password.result

  parameter_group_name   = aws_db_parameter_group.main.name
  db_subnet_group_name   = aws_db_subnet_group.main.name
  vpc_security_group_ids = [aws_security_group.database.id]

  multi_az               = false
  publicly_accessible    = false
  skip_final_snapshot    = true
  deletion_protection    = false

  backup_retention_period = 7
  backup_window          = "03:00-04:00"
  maintenance_window     = "mon:04:00-mon:05:00"

  enabled_cloudwatch_logs_exports = ["error", "general", "slowquery"]

  tags = {
    Name        = "${var.vpc_name}-${var.environment}-rds"
    Environment = var.environment
  }
}

# Outputs
output "rds_endpoint" {
  value       = aws_db_instance.csye6225.endpoint
  description = "RDS endpoint with port"
}

output "rds_address" {
  value       = aws_db_instance.csye6225.address
  description = "RDS endpoint hostname"
}

output "rds_port" {
  value       = aws_db_instance.csye6225.port
  description = "RDS port"
}

output "rds_database_name" {
  value       = aws_db_instance.csye6225.db_name
  description = "Database name"
}

output "rds_username" {
  value       = aws_db_instance.csye6225.username
  description = "Database master username"
}

output "rds_password" {
  value       = random_password.db_password.result
  description = "Database master password"
  sensitive   = true
}