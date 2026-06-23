# Runbook · Day-2 operations

> Operational procedures for the platform once it's deployed. A runbook is itself an IaC best
> practice — operational knowledge written down, not tribal.

---

## Connecting to the cluster

After `terraform apply` in an environment, configure `kubectl`:

```bash
aws eks update-kubeconfig --name <cluster_name> --region <region>
kubectl get nodes        # should list your worker nodes
kubectl get pods -A      # platform add-ons run in kube-system / argocd
```

The cluster name is a Terraform output: `terraform output cluster_name`.

---

## Accessing Argo CD

```bash
kubectl -n argocd get secret argocd-initial-admin-secret \
  -o jsonpath="{.data.password}" | base64 -d   # initial admin password
kubectl -n argocd port-forward svc/argocd-server 8080:443
# open https://localhost:8080  (user: admin)
```

---

## Common operations

| Task | How |
|---|---|
| Preview any change | `terraform plan` — always do this first |
| Scale node group | Edit `node_desired_size` in the env's `terraform.tfvars`, `apply` |
| Upgrade Kubernetes | Bump `kubernetes_version` variable, `apply` (control plane first, then nodes) |
| Rotate DB password | Managed in Secrets Manager; trigger rotation or taint the secret |
| See what's deployed | `terraform state list` |
| Inspect one resource | `terraform state show module.eks.aws_eks_cluster.this` |

---

## Troubleshooting

**`terraform apply` hangs on EKS creation**
Control plane creation takes 10–15 minutes. This is normal. Node groups add another 5.

**"Error acquiring the state lock"**
Someone (or a failed run) holds the DynamoDB lock. Verify no one else is applying, then:
```bash
terraform force-unlock <LOCK_ID>
```

**Pods stuck in `Pending`**
Usually no schedulable nodes (check `kubectl get nodes`) or the node group is scaling up. Check
the cluster-autoscaler / node group desired size.

**Add-on can't access AWS (AccessDenied)**
An IRSA role is missing a permission. Check the role/policy in `modules/irsa` and the service
account annotation.

---

## 🔻 Teardown (do this to stop billing!)

Destroy in **reverse dependency order** — environments first, bootstrap last:

```bash
# 1. Tear down each environment.
cd environments/dev && terraform destroy

# 2. Optionally remove the shared foundation (only if no env still uses it).
#    Note: the S3 state bucket has a prevent_destroy guard — see bootstrap/README.md.
cd ../../bootstrap && terraform destroy
```

> 💡 If `destroy` fails because of leftover load balancers or ENIs created by Kubernetes
> add-ons, delete the Kubernetes Service/Ingress objects first (which removes the AWS LBs), then
> re-run `destroy`. This is the classic "Terraform didn't create it, so it can't delete it" gotcha
> with Kubernetes-managed cloud resources.

---

## Pre-flight checklist before touching prod

- [ ] `terraform plan` reviewed by a second person
- [ ] Plan shows **no unexpected destroys** (look for `-` lines)
- [ ] Change is going through CI, not a local laptop apply
- [ ] Backups confirmed for any stateful resource being changed
- [ ] Rollback plan understood (revert the commit, re-apply)
