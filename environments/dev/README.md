# Environment: `dev`

The composition layer for the **dev** environment. It calls the reusable modules in
[`../../modules`](../../modules) and wires their outputs together. It declares almost no
resources directly — that's the point: environments are thin, modules do the work.

## Before you apply

1. Run [`bootstrap/`](../../bootstrap) once and copy its outputs into [`backend.tf`](backend.tf)
   (replace `idp-tfstate-CHANGE_ME` with the real bucket name).
2. Authenticate to AWS (`aws configure` or SSO).

## Deploy

```bash
terraform init
terraform plan
terraform apply
```

Then connect:

```bash
$(terraform output -raw kubeconfig_command)   # configures kubectl
kubectl get nodes
kubectl get pods -A
```

## ⚠️ Tear down to stop billing

```bash
terraform destroy
```

See [`../../docs/runbook.md`](../../docs/runbook.md) for the teardown gotcha with
Kubernetes-created load balancers.

## How dev differs from prod

| Knob | dev | prod (see `../prod`) |
|---|---|---|
| NAT gateways | 1 (shared) | 1 per AZ |
| RDS multi-AZ | off | on |
| RDS deletion protection | off | on |
| Node count / size | small | larger |

Same modules — the difference is entirely in `terraform.tfvars`. That's the IaC payoff.
