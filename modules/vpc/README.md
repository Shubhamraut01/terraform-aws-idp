# Module: `vpc`

A production-shaped VPC: public + private subnets across multiple AZs, internet + NAT gateways,
route tables, and optional flow logs. Subnets are tagged for EKS load-balancer discovery.

## Usage

```hcl
module "vpc" {
  source = "../../modules/vpc"

  name                    = "dev"
  cidr_block              = "10.0.0.0/16"
  availability_zone_count = 2
  single_nat_gateway      = true   # cheap for dev; set false for prod HA
}
```

## Inputs

| Name | Description | Default |
|---|---|---|
| `name` | Name prefix for resources | _required_ |
| `cidr_block` | VPC IPv4 CIDR | `10.0.0.0/16` |
| `availability_zone_count` | Number of AZs to span (1–4) | `2` |
| `single_nat_gateway` | One shared NAT vs one per AZ | `true` |
| `enable_flow_logs` | Send flow logs to CloudWatch | `true` |
| `tags` | Extra tags | `{}` |

## Outputs

| Name | Description |
|---|---|
| `vpc_id` | The VPC ID |
| `public_subnet_ids` | Public subnet IDs |
| `private_subnet_ids` | Private subnet IDs |
| `availability_zones` | AZs spanned |

## Design notes

- **Public vs private** is the core security idea: nothing with data sits in a public subnet.
- **`single_nat_gateway`** is the main dev-vs-prod cost lever — NAT gateways are billed hourly +
  per-GB, so dev shares one and prod uses one per AZ for resilience.
- Subnet tags (`kubernetes.io/role/elb`) let the AWS Load Balancer Controller auto-discover where
  to place load balancers — see [`modules/platform-addons`](../platform-addons).
