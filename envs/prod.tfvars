environment          = "prod"
vpc_cidr             = "10.30.0.0/16"
public_subnet_cidrs  = ["10.30.1.0/24", "10.30.2.0/24"]
private_subnet_cidrs = ["10.30.11.0/24", "10.30.12.0/24"]
instance_type        = "t3.small"
db_instance_class    = "db.t3.micro"
db_allocated_storage = 20
db_multi_az          = true
