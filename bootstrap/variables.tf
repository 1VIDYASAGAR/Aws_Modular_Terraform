variable "state_bucket_name" {
  type        = string
  description = "Globally unique name for the S3 bucket storing Terraform remote state."
}

variable "admin_principal_arn" {
  type        = string
  description = "ARN of the IAM user allowed to assume the Terraform deploy role."
}

variable "lock_table_name" {
  type        = string
  description = "Name of the DynamoDB table used for Terraform state locking."
  default     = "uc02-terraform-locks"
}

variable "deploy_role_name" {
  type        = string
  description = "Name of the IAM role assumed by Terraform to deploy infrastructure."
  default     = "uc02-terraform-deploy"
}
