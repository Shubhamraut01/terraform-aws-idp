# ---- OUTPUTS surfaced after `terraform apply` -----------------------------

output "cluster_name" {
  description = "EKS cluster name. Run: aws eks update-kubeconfig --name <this> --region <region>"
  value       = module.eks.cluster_name
}

output "cluster_endpoint" {
  description = "Kubernetes API endpoint."
  value       = module.eks.cluster_endpoint
}

output "vpc_id" {
  description = "ID of the VPC."
  value       = module.vpc.vpc_id
}

output "database_endpoint" {
  description = "RDS connection endpoint (host:port)."
  value       = module.rds.endpoint
}

output "database_credentials_secret_arn" {
  description = "Secrets Manager ARN holding the DB credentials."
  value       = module.rds.credentials_secret_arn
}

output "installed_addons" {
  description = "Platform add-ons that were installed."
  value       = module.platform_addons.installed_addons
}

output "kubeconfig_command" {
  description = "Copy-paste command to configure kubectl for this cluster."
  value       = "aws eks update-kubeconfig --name ${module.eks.cluster_name} --region ${var.region}"
}
