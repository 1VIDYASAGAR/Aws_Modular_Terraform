output "state_bucket_name" {
  description = "Name of the S3 bucket created for Terraform remote state."
  value       = aws_s3_bucket.state.bucket
}

output "lock_table_name" {
  description = "Name of the DynamoDB table created for Terraform state locking."
  value       = aws_dynamodb_table.locks.name
}

output "deploy_role_arn" {
  description = "ARN of the IAM role assumed by Terraform for deployments."
  value       = aws_iam_role.deploy.arn
}
