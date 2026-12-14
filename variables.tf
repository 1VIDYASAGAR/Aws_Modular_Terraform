variable "environment" {
  type        = string
  description = "Deployment environment name (dev, test, or prod)."

  validation {
    condition     = contains(["dev", "test", "prod"], var.environment)
    error_message = "environment must be one of: dev, test, prod."
  }
}

variable "deploy_role_arn" {
  type        = string
  description = "ARN of the IAM role assumed by Terraform for deployments."
}

variable "vpc_cidr" {
  type        = string
  description = "CIDR block for the environment VPC."
}

variable "public_subnet_cidrs" {
  type        = list(string)
  description = "List of two CIDR blocks for public subnets."

  validation {
    condition     = length(var.public_subnet_cidrs) == 2
    error_message = "public_subnet_cidrs must contain exactly 2 CIDR blocks."
  }
}

variable "private_subnet_cidrs" {
  type        = list(string)
  description = "List of two CIDR blocks for private subnets."

  validation {
    condition     = length(var.private_subnet_cidrs) == 2
    error_message = "private_subnet_cidrs must contain exactly 2 CIDR blocks."
  }
}

variable "instance_type" {
  type        = string
  description = "EC2 instance type for the web tier."
  default     = "t3.micro"
}

variable "db_instance_class" {
  type        = string
  description = "RDS MySQL instance class."
  default     = "db.t3.micro"
}

variable "db_allocated_storage" {
  type        = number
  description = "Allocated storage in GiB for RDS MySQL."
  default     = 20
}

variable "db_multi_az" {
  type        = bool
  description = "Whether Multi-AZ is enabled for RDS MySQL."
}
