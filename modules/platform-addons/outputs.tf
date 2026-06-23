# ---- OUTPUTS --------------------------------------------------------------

output "argocd_installed" {
  description = "Whether Argo CD was installed."
  value       = var.enable_argocd
}

output "argocd_namespace" {
  description = "Namespace Argo CD is installed in (if enabled)."
  value       = var.enable_argocd ? "argocd" : null
}

output "installed_addons" {
  description = "List of add-ons that were enabled."
  value = compact([
    var.enable_argocd ? "argocd" : "",
    var.enable_aws_load_balancer_controller ? "aws-load-balancer-controller" : "",
    var.enable_external_dns ? "external-dns" : "",
    var.enable_metrics_server ? "metrics-server" : "",
  ])
}
