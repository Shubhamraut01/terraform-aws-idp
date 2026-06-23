# Environment: `staging`

A production-like environment for rehearsing changes before they reach prod. Like `prod`, the
`.tf` files are identical to [`../dev`](../dev) — only [`backend.tf`](backend.tf) and
[`terraform.tfvars`](terraform.tfvars) differ.

Staging deliberately mirrors prod's **topology** (per-AZ NAT, multi-AZ database) at smaller
**size**, so networking and HA behaviour is tested here first — but it stays cheaper and is safe
to tear down.

```bash
terraform init && terraform plan && terraform apply
terraform destroy   # safe here
```
