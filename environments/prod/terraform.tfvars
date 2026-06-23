# prod environment values — tuned for HIGH AVAILABILITY and SAFETY.
# Identical modules to dev; only these values differ. THAT is the IaC payoff.

project     = "idp"
environment = "prod"
region      = "us-east-1"

vpc_cidr                = "10.10.0.0/16" # separate range from dev/staging
availability_zone_count = 3              # spread across 3 AZs for resilience

kubernetes_version  = "1.30"
node_instance_types = ["m5.large"] # larger, on-demand nodes
node_desired_size   = 3
node_max_size       = 10

single_nat_gateway = false # one NAT per AZ — no single point of failure

db_instance_class      = "db.r6g.large" # production-grade DB
db_multi_az            = true           # standby in another AZ
db_deletion_protection = true           # cannot be deleted by accident
