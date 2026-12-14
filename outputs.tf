output "vpc_id" {
  description = "ID of the environment VPC."
  value       = module.network.vpc_id
}

output "web_public_ip" {
  description = "Public IP address of the web tier EC2 instance."
  value       = module.compute.public_ip
}

output "db_endpoint" {
  description = "Endpoint address of the RDS MySQL instance."
  value       = module.database.endpoint
}

output "db_master_secret_arn" {
  description = "ARN of the Secrets Manager secret for the RDS master user password."
  value       = module.database.master_user_secret_arn
}
