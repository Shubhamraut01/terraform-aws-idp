###############################################################################
# PLATFORM ADD-ONS MODULE — what makes the cluster actually usable.
#
# Installs cluster services via Helm (the Kubernetes package manager), straight
# from Terraform. Note: this module uses the `helm` and `kubernetes` providers,
# which the CALLING environment configures using the eks module's outputs.
#
# Teaching moment: a single Terraform run here spans THREE providers — aws (for
# IRSA roles, done in the env), kubernetes, and helm. One tool, the whole stack.
###############################################################################

terraform {
  required_version = ">= 1.5"
  required_providers {
    helm = {
      source  = "hashicorp/helm"
      version = "~> 2.12"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.27"
    }
  }
}

# -----------------------------------------------------------------------------
# Metrics Server — required for Horizontal Pod Autoscaling and `kubectl top`.
# -----------------------------------------------------------------------------
resource "helm_release" "metrics_server" {
  count = var.enable_metrics_server ? 1 : 0

  name       = "metrics-server"
  repository = "https://kubernetes-sigs.github.io/metrics-server/"
  chart      = "metrics-server"
  namespace  = "kube-system"
  version    = "3.12.1"
}

# -----------------------------------------------------------------------------
# AWS Load Balancer Controller — provisions real ALBs/NLBs from Kubernetes
# Ingress/Service objects. Uses IRSA for its AWS permissions.
# -----------------------------------------------------------------------------
resource "helm_release" "aws_lb_controller" {
  count = var.enable_aws_load_balancer_controller ? 1 : 0

  name       = "aws-load-balancer-controller"
  repository = "https://aws.github.io/eks-charts"
  chart      = "aws-load-balancer-controller"
  namespace  = "kube-system"
  version    = "1.8.1"

  set {
    name  = "clusterName"
    value = var.cluster_name
  }
  set {
    name  = "region"
    value = var.region
  }
  set {
    name  = "vpcId"
    value = var.vpc_id
  }
  # Use the pre-created service account wired to its IRSA role.
  set {
    name  = "serviceAccount.create"
    value = "true"
  }
  set {
    name  = "serviceAccount.name"
    value = "aws-load-balancer-controller"
  }
  set {
    name  = "serviceAccount.annotations.eks\\.amazonaws\\.com/role-arn"
    value = var.aws_load_balancer_controller_role_arn
  }
}

# -----------------------------------------------------------------------------
# External DNS — keeps Route 53 records in sync with cluster services.
# -----------------------------------------------------------------------------
resource "helm_release" "external_dns" {
  count = var.enable_external_dns ? 1 : 0

  name       = "external-dns"
  repository = "https://kubernetes-sigs.github.io/external-dns/"
  chart      = "external-dns"
  namespace  = "kube-system"
  version    = "1.15.0"

  set {
    name  = "provider"
    value = "aws"
  }
  set {
    name  = "serviceAccount.annotations.eks\\.amazonaws\\.com/role-arn"
    value = var.external_dns_role_arn
  }
}

# -----------------------------------------------------------------------------
# Argo CD — GitOps. Once installed, your APPLICATIONS deploy themselves by
# syncing from Git. Terraform builds the platform; Argo CD deploys onto it.
# -----------------------------------------------------------------------------
resource "helm_release" "argocd" {
  count = var.enable_argocd ? 1 : 0

  name             = "argocd"
  repository       = "https://argoproj.github.io/argo-helm"
  chart            = "argo-cd"
  namespace        = "argocd"
  create_namespace = true
  version          = var.argocd_chart_version
}
