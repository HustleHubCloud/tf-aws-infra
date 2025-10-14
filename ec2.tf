# Data source to get the latest custom AMI
# Using executable-users to find AMIs shared with this account
data "aws_ami" "webapp" {
  most_recent = true

  # Find AMIs that this account has permission to execute
  # This includes AMIs shared from other accounts
  executable_users = ["self"]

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

# EC2 Instance
resource "aws_instance" "webapp" {
  ami                         = data.aws_ami.webapp.id
  instance_type               = var.instance_type
  subnet_id                   = aws_subnet.public[0].id
  vpc_security_group_ids      = [aws_security_group.application.id]
  associate_public_ip_address = true
  disable_api_termination     = false

  root_block_device {
    volume_size           = 25
    volume_type           = "gp2"
    delete_on_termination = true
    encrypted             = true
  }

  user_data = <<-EOF
    #!/bin/bash
    systemctl start webapp
    systemctl status webapp
    echo "Application started at $(date)" >> /var/log/webapp/startup.log
  EOF

  tags = {
    Name        = "${local.resource_prefix}-webapp-instance"
    Environment = var.environment
  }

  lifecycle {
    create_before_destroy = true
  }
}