variable "aws_region" {
  description = "AWS region for deploying resources"
  type        = string
  default     = "us-east-1"
}

variable "vpc_name" {
  description = "Name prefix for the VPC and its resources"
  type        = string
  default     = "csye6225"
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "environment" {
  description = "Environment name (dev or demo)"
  type        = string
  default     = "dev"
  validation {
    condition     = contains(["dev", "demo"], var.environment)
    error_message = "Environment must be either dev or demo."
  }
}

variable "availability_zones" {
  description = "List of availability zones to use for subnets"
  type        = list(string)
  default     = []
}

variable "public_subnet_cidrs" {
  description = "CIDR blocks for public subnets"
  type        = list(string)
  default = [
    "10.0.1.0/24",
    "10.0.2.0/24",
    "10.0.3.0/24"
  ]
  validation {
    condition     = length(var.public_subnet_cidrs) >= 3
    error_message = "At least 3 public subnet CIDR blocks are required."
  }
}

variable "private_subnet_cidrs" {
  description = "CIDR blocks for private subnets"
  type        = list(string)
  default = [
    "10.0.101.0/24",
    "10.0.102.0/24",
    "10.0.103.0/24"
  ]
  validation {
    condition     = length(var.private_subnet_cidrs) >= 3
    error_message = "At least 3 private subnet CIDR blocks are required."
  }
  validation {
    condition     = length(var.public_subnet_cidrs) == length(var.private_subnet_cidrs)
    error_message = "Number of public and private subnets must match."
  }
}

variable "app_port" {
  description = "Port on which the application runs"
  type        = number
  default     = 8080
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t2.micro"
}

variable "key_pair_name" {
  description = "Key pair name to access EC2"
  type        = string
  default     = "csye6225-key"
}

variable "ami_id" {
  description = "AMI ID for the webapp EC2"
  type        = string
}

# Database Variables
variable "db_engine" {
  description = "Database engine (mysql|postgres|mariadb)"
  type        = string
  default     = "mysql"
  validation {
    condition     = contains(["mysql", "postgres", "mariadb"], var.db_engine)
    error_message = "Database engine must be mysql, postgres, or mariadb."
  }
}

variable "db_engine_version" {
  description = "RDS engine version"
  type        = string
  default     = "8.0"
}

variable "db_instance_class" {
  description = "RDS instance class"
  type        = string
  default     = "db.t3.micro"
}

variable "db_master_username" {
  description = "Master username for RDS"
  type        = string
  default     = "csye6225"
}

variable "db_name" {
  description = "Database name"
  type        = string
  default     = "csye6225"
}

variable "db_port" {
  description = "Database port number"
  type        = number
  default     = 3306
}

variable "db_parameter_group_family" {
  description = "DB parameter group family (e.g., mysql8.0, postgres17, mariadb10.6)"
  type        = string
  default     = "mysql8.0"
}

# Application User Variables
variable "app_user" {
  description = "Non-privileged user for running the application"
  type        = string
  default     = "webapp"
}

variable "app_group" {
  description = "Group for the application user"
  type        = string
  default     = "webapp"
}

variable "app_directory" {
  description = "Directory where the application is installed"
  type        = string
  default     = "/opt/webapp"
}