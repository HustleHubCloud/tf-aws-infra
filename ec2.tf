# Data source to fetch the latest webapp AMI
data "aws_ami" "webapp" {
  most_recent = true
  owners      = ["self"]

  filter {
    name   = "name"
    values = ["csye6225-webapp-*"]
  }

  filter {
    name   = "state"
    values = ["available"]
  }
}

# Application Security Group
resource "aws_security_group" "application" {
  name        = "${local.resource_prefix}-application-sg"
  description = "Security group for web application instances"
  vpc_id      = aws_vpc.main.id

  ingress {
    description = "SSH from anywhere"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "HTTP from anywhere"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "HTTPS from anywhere"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "Application port"
    from_port   = var.app_port
    to_port     = var.app_port
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "Allow all outbound"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name        = "${local.resource_prefix}-application-sg"
    Environment = var.environment
  }
}

# EC2 Instance for Web Application
resource "aws_instance" "webapp" {
  ami                         = data.aws_ami.webapp.id
  instance_type               = var.instance_type
  key_name                    = var.key_pair_name
  iam_instance_profile        = aws_iam_instance_profile.webapp_profile.name
  subnet_id                   = aws_subnet.public[0].id
  vpc_security_group_ids      = [aws_security_group.application.id]
  associate_public_ip_address = true
  disable_api_termination     = false

  root_block_device {
    volume_size           = 25
    volume_type           = "gp3"
    delete_on_termination = true
    encrypted             = true
  }

  user_data = base64encode(templatefile("${path.module}/user_data.sh", {
    db_host        = aws_db_instance.csye6225.address
    db_port        = aws_db_instance.csye6225.port
    db_name        = aws_db_instance.csye6225.db_name
    db_user        = aws_db_instance.csye6225.username
    db_password    = random_password.db_password.result
    s3_bucket      = aws_s3_bucket.images.bucket
    aws_region     = var.aws_region
    app_port       = var.app_port
    app_user       = var.app_user
    app_group      = var.app_group
  }))

  tags = {
    Name        = "${local.resource_prefix}-webapp-instance"
    Environment = var.environment
  }

  depends_on = [
    aws_db_instance.csye6225,
    aws_s3_bucket.images,
    aws_iam_instance_profile.webapp_profile
  ]

  lifecycle {
    create_before_destroy = true
  }
}

# Outputs
output "ec2_public_ip" {
  value       = aws_instance.webapp.public_ip
  description = "Public IP of the EC2 instance"
}

output "ec2_instance_id" {
  value       = aws_instance.webapp.id
  description = "EC2 instance ID"
}