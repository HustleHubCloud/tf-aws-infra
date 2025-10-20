# Subnet group using *private* subnets created in your VPC
resource "aws_db_subnet_group" "main" {
  name       = "${var.vpc_name}-${var.environment}-db-subnet"
  subnet_ids = aws_subnet.private[*].id
}

# Parameter group matching engine + version
resource "aws_db_parameter_group" "main" {
  name        = "${var.vpc_name}-${var.environment}-db-params"
  family      = "${var.db_engine}${var.db_engine == "mysql" ? var.db_engine_version : ""}" # e.g., "mysql8.0"
  description = "Custom DB parameter group"
}

# RDS instance (private)
resource "aws_db_instance" "csye6225" {
  identifier             = "csye6225"
  engine                 = var.db_engine
  engine_version         = var.db_engine_version
  instance_class         = var.db_instance_class
  allocated_storage      = 20
  db_name                = var.db_name
  username               = var.db_master_username
  password               = var.db_master_password
  parameter_group_name   = aws_db_parameter_group.main.name
  db_subnet_group_name   = aws_db_subnet_group.main.name
  vpc_security_group_ids = [aws_security_group.database.id]
  multi_az               = false
  publicly_accessible    = false
  skip_final_snapshot    = true
  deletion_protection    = false

  # Ensure it’s in the private subnets of the VPC created by Terraform
}

output "rds_endpoint" {
  value       = aws_db_instance.csye6225.address
  description = "RDS endpoint hostname"
}
