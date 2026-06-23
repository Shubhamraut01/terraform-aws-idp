# ---- OUTPUTS --------------------------------------------------------------

output "cluster_name" {
  description = "Name of the EKS cluster."
  value       = aws_eks_cluster.this.name
}

output "cluster_endpoint" {
  description = "Endpoint URL of the Kubernetes API server."
  value       = aws_eks_cluster.this.endpoint
}

output "cluster_certificate_authority_data" {
  description = "Base64 CA cert for authenticating to the cluster (used by kubectl/helm providers)."
  value       = aws_eks_cluster.this.certificate_authority[0].data
}

output "cluster_version" {
  description = "Kubernetes version running on the control plane."
  value       = aws_eks_cluster.this.version
}

output "oidc_provider_arn" {
  description = "ARN of the cluster's IAM OIDC provider — pass this to the irsa module."
  value       = aws_iam_openid_connect_provider.this.arn
}

output "oidc_provider_url" {
  description = "URL (issuer) of the cluster's OIDC provider, without the https:// prefix."
  value       = replace(aws_iam_openid_connect_provider.this.url, "https://", "")
}

output "node_role_arn" {
  description = "IAM role ARN attached to worker nodes."
  value       = aws_iam_role.node.arn
}

output "cluster_security_group_id" {
  description = "The EKS-managed cluster security group attached to nodes. Use as an allowed source for databases."
  value       = aws_eks_cluster.this.vpc_config[0].cluster_security_group_id
}
