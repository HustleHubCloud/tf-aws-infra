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
    volume_type           = "gp2"
    delete_on_termination = true
    encrypted             = true
  }

  user_data = <<-EOF
    #!/bin/bash
    set -euo pipefail

    # Write environment variables to /etc/webapp.env
    cat >/etc/webapp.env <<ENVVARS
DB_HOST=${aws_db_instance.csye6225.address}
DB_PORT=3306
DB_NAME=${var.db_name}
DB_USER=${var.db_master_username}
DB_PASSWORD=${var.db_master_password}
S3_BUCKET=${aws_s3_bucket.images.bucket}
NODE_ENV=production
PORT=${var.app_port}
ENVVARS

    # Secure environment file
    chown root:root /etc/webapp.env
    chmod 600 /etc/webapp.env

    # Reload and enable the service
    systemctl daemon-reload
    systemctl enable webapp
    systemctl start webapp

    echo "Webapp started successfully on $(date)" >> /var/log/webapp/startup.log
  EOF

  tags = {
    Name        = "${local.resource_prefix}-webapp-instance"
    Environment = var.environment
  }

  lifecycle {
    create_before_destroy = true
  }
}

