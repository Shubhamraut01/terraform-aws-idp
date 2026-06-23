# staging environment values — a middle ground between dev and prod, used to
# rehearse changes against a production-like setup before they reach prod.

project     = "idp"
environment = "staging"
region      = "us-east-1"

vpc_cidr                = "10.20.0.0/16"
availability_zone_count = 2

kubernetes_version  = "1.30"
node_instance_types = ["t3.large"]
node_desired_size   = 2
node_max_size       = 6

single_nat_gateway = false # mirror prod's per-AZ NAT to catch networking issues early

db_instance_class      = "db.t3.medium"
db_multi_az            = true
db_deletion_protection = false # staging can be torn down
