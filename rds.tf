# Database Security Group
resource "aws_security_group" "database" {
  name        = "${var.vpc_name}-${var.environment}-database-sg"
  description = "Allow MySQL access from application SG only"
  vpc_id      = aws_vpc.main.id

  ingress {
    description     = "Allow DB access from App SG"
    from_port       = 3306
    to_port         = 3306
    protocol        = "tcp"
    security_groups = [aws_security_group.application.id] # Source: Application SG
  }

  egress {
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


# Subnet group using *private* subnets created in your VPC
resource "aws_db_subnet_group" "main" {
  name       = "${var.vpc_name}-${var.environment}-db-subnet"
  subnet_ids = aws_subnet.private[*].id

  tags = {
    Name        = "${var.vpc_name}-${var.environment}-db-subnet"
    Environment = var.environment
  }
}

# Parameter group matching engine + version
resource "aws_db_parameter_group" "main" {
  name        = "${var.vpc_name}-${var.environment}-db-params"
  family      = "${var.db_engine}${var.db_engine == "mysql" ? var.db_engine_version : ""}" # e.g., "mysql8.0"
  description = "Custom DB parameter group"

  tags = {
    Name        = "${var.vpc_name}-${var.environment}-db-params"
    Environment = var.environment
  }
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

  tags = {
    Name        = "${var.vpc_name}-${var.environment}-rds"
    Environment = var.environment
  }
}

output "rds_endpoint" {
  value       = aws_db_instance.csye6225.address
  description = "RDS endpoint hostname"
}
