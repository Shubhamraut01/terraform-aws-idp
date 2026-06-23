# Module: `platform-addons`

Installs the cluster services that make EKS actually usable, via Helm: Argo CD (GitOps), the AWS
Load Balancer Controller, External DNS, and Metrics Server.

## Provider requirement

This module uses the `helm` and `kubernetes` providers. The **calling environment** must
configure them using the `eks` module's outputs, e.g.:

```hcl
provider "kubernetes" {
  host                   = module.eks.cluster_endpoint
  cluster_ca_certificate = base64decode(module.eks.cluster_certificate_authority_data)
  exec {
    api_version = "client.authentication.k8s.io/v1beta1"
    command     = "aws"
    args        = ["eks", "get-token", "--cluster-name", module.eks.cluster_name]
  }
}

provider "helm" {
  kubernetes {
    host                   = module.eks.cluster_endpoint
    cluster_ca_certificate = base64decode(module.eks.cluster_certificate_authority_data)
    exec {
      api_version = "client.authentication.k8s.io/v1beta1"
      command     = "aws"
      args        = ["eks", "get-token", "--cluster-name", module.eks.cluster_name]
    }
  }
}
```

## Inputs

| Name | Description | Default |
|---|---|---|
| `cluster_name`, `vpc_id`, `region` | Cluster context | _required_ |
| `enable_argocd` | Install Argo CD | `true` |
| `enable_aws_load_balancer_controller` | Install LB controller | `true` |
| `aws_load_balancer_controller_role_arn` | IRSA role for the controller | `""` |
| `enable_external_dns` | Install External DNS | `false` |
| `enable_metrics_server` | Install Metrics Server | `true` |

## The GitOps idea

Terraform installs Argo CD. From then on, your *applications* are deployed by Argo CD syncing
from a Git repo — not by Terraform. This is a clean separation of concerns: **Terraform owns
infrastructure, Argo CD owns application delivery.** See the runbook for how to reach the Argo CD
UI after install.
