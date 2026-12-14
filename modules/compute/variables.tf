variable "name" {
  type        = string
  description = "Resource name prefix."
}

variable "vpc_id" {
  type        = string
  description = "VPC ID where compute resources are deployed."
}

variable "subnet_id" {
  type        = string
  description = "Subnet ID for the EC2 instance."
}

variable "instance_type" {
  type        = string
  description = "EC2 instance type."
}
