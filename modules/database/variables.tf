variable "name" {
  type        = string
  description = "Resource name prefix."
}

variable "vpc_id" {
  type        = string
  description = "VPC ID where database resources are deployed."
}

variable "private_subnet_ids" {
  type        = list(string)
  description = "List of private subnet IDs for the DB subnet group."
}

variable "allowed_security_group_id" {
  type        = string
  description = "Security group ID permitted to connect to MySQL."
}

variable "instance_class" {
  type        = string
  description = "RDS instance class."
}

variable "allocated_storage" {
  type        = number
  description = "Allocated storage in GiB."
}

variable "multi_az" {
  type        = bool
  description = "Whether the RDS instance is deployed across multiple Availability Zones."
}

variable "deletion_protection" {
  type        = bool
  description = "Whether deletion protection is enabled on the RDS instance."
}
