output "vpc_id" {
  description = "ID of the VPC"
  value       = aws_vpc.main.id
}

output "vpc_cidr" {
  description = "CIDR block of the VPC"
  value       = aws_vpc.main.cidr_block
}

output "public_subnet_ids" {
  description = "List of public subnet IDs"
  value       = aws_subnet.public[*].id
}

output "private_subnet_ids" {
  description = "List of private subnet IDs"
  value       = aws_subnet.private[*].id
}

output "internet_gateway_id" {
  description = "ID of the Internet Gateway"
  value       = aws_internet_gateway.main.id
}

output "public_route_table_id" {
  description = "ID of the public route table"
  value       = aws_route_table.public.id
}

output "private_route_table_id" {
  description = "ID of the private route table"
  value       = aws_route_table.private.id
}

output "availability_zones" {
  description = "List of availability zones used"
  value       = local.azs
}

output "instance_id" {
  value       = aws_instance.webapp.id
  description = "ID of the EC2 instance"
}

output "instance_public_ip" {
  value       = aws_instance.webapp.public_ip
  description = "Public IP address of the EC2 instance"
}

output "instance_public_dns" {
  value       = aws_instance.webapp.public_dns
  description = "Public DNS name of the EC2 instance"
}

output "application_url" {
  value       = "http://${aws_instance.webapp.public_ip}:${var.app_port}"
  description = "URL to access the application"
}

output "security_group_id" {
  value       = aws_security_group.application.id
  description = "ID of the application security group"
}

output "ami_id" {
  value       = data.aws_ami.webapp.id
  description = "ID of the AMI used for the instance"
}