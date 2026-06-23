# Environment: `prod`

The production environment. **The `.tf` files here are byte-for-byte identical to
[`../dev`](../dev)** — the only differences are [`backend.tf`](backend.tf) (a different state
key) and [`terraform.tfvars`](terraform.tfvars) (production-grade values).

That's the headline lesson of this whole repo: **same modules, different inputs.** Consistency
between environments is guaranteed by construction, not by discipline.

## What prod hardens vs. dev

| Knob | dev | prod |
|---|---|---|
| Availability zones | 2 | **3** |
| NAT gateways | 1 shared | **1 per AZ** (no SPOF) |
| Node type / max | t3.medium / 4 | **m5.large / 10** |
| RDS multi-AZ | off | **on** |
| RDS deletion protection | off | **on** (+ final snapshot) |

## Deploy

```bash
terraform init      # uses the prod/ state key
terraform plan      # ⚠️ review every line, especially destroys, before prod
terraform apply
```

> 🔒 In a real org, prod is applied **only through CI** (see
> [`.github/workflows/ci.yml`](../../.github/workflows/ci.yml)) after PR review — never from a
> laptop. The remote state + locking from `bootstrap/` is what makes that safe.
