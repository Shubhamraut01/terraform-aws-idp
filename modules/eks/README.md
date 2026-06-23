# Module: `eks`

Provisions a managed Kubernetes cluster on AWS EKS: control plane, an OIDC provider for IRSA, an
autoscaling managed node group, and the core add-ons (VPC CNI, CoreDNS, kube-proxy).

## Usage

```hcl
module "eks" {
  source = "../../modules/eks"

  cluster_name       = "dev"
  kubernetes_version = "1.30"
  subnet_ids         = module.vpc.private_subnet_ids

  node_instance_types = ["t3.medium"]
  node_desired_size   = 2
  node_min_size       = 1
  node_max_size       = 4
  node_capacity_type  = "ON_DEMAND"
}
```

## Key inputs

| Name | Description | Default |
|---|---|---|
| `cluster_name` | Cluster name | _required_ |
| `kubernetes_version` | Control-plane K8s version | `1.30` |
| `subnet_ids` | Subnets for the cluster (use private) | _required_ |
| `node_instance_types` | Worker EC2 types | `["t3.medium"]` |
| `node_min/desired/max_size` | Autoscaling bounds | `1 / 2 / 4` |
| `node_capacity_type` | `ON_DEMAND` or `SPOT` | `ON_DEMAND` |
| `public_access_cidrs` | CIDRs allowed to reach the API | `["0.0.0.0/0"]` |

## Key outputs

| Name | Description |
|---|---|
| `cluster_name`, `cluster_endpoint` | For `kubectl`/providers |
| `cluster_certificate_authority_data` | CA for cluster auth |
| `oidc_provider_arn` / `oidc_provider_url` | **Feed these to the `irsa` module** |

## Design notes

- **OIDC provider** is created here because IRSA (per-pod IAM) depends on it. The `irsa` module
  consumes `oidc_provider_arn`/`oidc_provider_url`.
- **`ignore_changes` on desired_size** prevents Terraform from fighting the Kubernetes autoscaler.
- **`SPOT` capacity** can cut node costs ~70% for fault-tolerant workloads.
- ⚠️ `public_access_cidrs` defaults to open for demo convenience — **lock it down in production.**
