environment          = "dev"
vpc_cidr             = "10.10.0.0/16"
public_subnet_cidrs  = ["10.10.1.0/24", "10.10.2.0/24"]
private_subnet_cidrs = ["10.10.11.0/24", "10.10.12.0/24"]
instance_type        = "t3.micro"
db_instance_class    = "db.t3.micro"
db_allocated_storage = 20
db_multi_az          = false
