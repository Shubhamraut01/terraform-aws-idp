# Module: `rds`

A managed PostgreSQL database, configured the secure way: private subnets, encrypted at rest,
auto-generated credentials in Secrets Manager, and a security group that only admits the app.

## Usage

```hcl
module "rds" {
  source = "../../modules/rds"

  identifier                 = "dev-app"
  vpc_id                     = module.vpc.vpc_id
  subnet_ids                 = module.vpc.private_subnet_ids
  allowed_security_group_ids = [module.eks_node_sg_id]  # only EKS nodes can connect

  instance_class = "db.t3.micro"
  multi_az       = false   # true in prod
}
```

## Key inputs

| Name | Description | Default |
|---|---|---|
| `identifier` | DB name/identifier | _required_ |
| `vpc_id` / `subnet_ids` | Network (use private subnets) | _required_ |
| `allowed_security_group_ids` | SGs permitted to connect on 5432 | `[]` |
| `instance_class` | Size | `db.t3.micro` |
| `multi_az` | HA standby in another AZ | `false` |
| `deletion_protection` | Block accidental deletion | `false` |

## Key outputs

| Name | Description |
|---|---|
| `endpoint` / `address` / `port` | How apps connect |
| `credentials_secret_arn` | Secrets Manager ARN for the credentials |

## Security notes

- **Never `publicly_accessible`** — the database is only reachable from inside the VPC.
- **Password is generated** by `random_password` and written to Secrets Manager; it is never in
  the codebase. (It *does* land in Terraform state — which is why state is encrypted; see bootstrap.)
- **`deletion_protection = true`** in prod also forces a final snapshot before any deletion.
