# dev environment values — tuned for low cost and fast iteration.
# Override anything here; the defaults in variables.tf already work.

project     = "idp"
environment = "dev"
region      = "us-east-1"

vpc_cidr                = "10.0.0.0/16"
availability_zone_count = 2

kubernetes_version  = "1.30"
node_instance_types = ["t3.medium"]
node_desired_size   = 2

db_instance_class = "db.t3.micro"
