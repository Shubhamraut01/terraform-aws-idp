# Module: `irsa`

Creates an IAM role that a **single Kubernetes service account** can assume, via the cluster's
OIDC provider. This is how you give a pod least-privilege AWS permissions without granting the
whole node broad access.

## Usage

```hcl
module "external_dns_irsa" {
  source = "../../modules/irsa"

  role_name            = "dev-external-dns"
  oidc_provider_arn    = module.eks.oidc_provider_arn
  oidc_provider_url    = module.eks.oidc_provider_url
  namespace            = "kube-system"
  service_account_name = "external-dns"

  inline_policy_json = data.aws_iam_policy_document.external_dns.json
}
```

Then annotate the Kubernetes service account so pods pick up the role:

```yaml
metadata:
  annotations:
    eks.amazonaws.com/role-arn: <module.external_dns_irsa.role_arn>
```

## Inputs

| Name | Description |
|---|---|
| `role_name` | IAM role name |
| `oidc_provider_arn` / `oidc_provider_url` | From the `eks` module outputs |
| `namespace` / `service_account_name` | The SA permitted to assume the role |
| `policy_arns` | Managed policy ARNs to attach |
| `inline_policy_json` | Custom least-privilege policy JSON |

## Why this matters

This is one of the most important AWS-on-Kubernetes security patterns. The trust policy pins the
role to `system:serviceaccount:<namespace>:<name>` — so even if another pod tries to assume it,
AWS refuses. Read [`main.tf`](main.tf) to see exactly how.
