This repository contains Terraform configuration files for setting up AWS networking infrastructure.

Resources Created

Networking Components:
- VPC with DNS support enabled
- 6 Subnets (3 public, 3 private) across 3 availability zones
- Internet Gateway attached to VPC
- Route Tables (public and private)
- Routes configured for internet access

Prerequisites:
- Terraform >= 1.0
- AWS CLI configured with appropriate credentials
- AWS account with necessary permissions

AWS Setup
Configure AWS CLI Profiles:
- aws configure --profile dev
- aws configure --profile demo

Configuration
Variables:
All infrastructure values are configurable through variables:
- region - AWS region
- vpc_cidr - CIDR block for VPC
- vpc_name - Name tag for VPC
- public_subnet_cidrs - List of public subnet CIDR blocks
- private_subnet_cidrs - List of private subnet CIDR blocks
- availability_zones - List of AZs for subnet distribution

CI/CD

GitHub Actions workflow validates Terraform configuration on pull requests:
- terraform fmt - Checks formatting
- terraform validate - Validates configuration syntax

