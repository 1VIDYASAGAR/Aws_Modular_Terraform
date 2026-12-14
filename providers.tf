provider "aws" {
  region = "ap-south-1"

  assume_role {
    role_arn = var.deploy_role_arn
  }

  default_tags {
    tags = {
      Project     = "UC02"
      ManagedBy   = "terraform"
      Environment = terraform.workspace
    }
  }
}
