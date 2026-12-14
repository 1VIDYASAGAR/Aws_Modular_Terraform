provider "aws" {
  region = "ap-south-1"

  default_tags {
    tags = {
      Project     = "UC02"
      ManagedBy   = "terraform"
      Environment = terraform.workspace
    }
  }
}
