# ---- INPUTS ---------------------------------------------------------------

variable "cluster_name" {
  description = "Name of the EKS cluster these add-ons install into."
  type        = string
}

variable "vpc_id" {
  description = "VPC ID (needed by the AWS Load Balancer Controller)."
  type        = string
}

variable "region" {
  description = "AWS region."
  type        = string
}

# --- Argo CD (GitOps) ---
variable "enable_argocd" {
  description = "Install Argo CD for GitOps application delivery."
  type        = bool
  default     = true
}

variable "argocd_chart_version" {
  description = "Helm chart version for Argo CD."
  type        = string
  default     = "7.6.12"
}

# --- AWS Load Balancer Controller ---
variable "enable_aws_load_balancer_controller" {
  description = "Install the AWS Load Balancer Controller (turns Ingress into ALBs)."
  type        = bool
  default     = true
}

variable "aws_load_balancer_controller_role_arn" {
  description = "IRSA role ARN for the LB controller's service account (from the irsa module)."
  type        = string
  default     = ""
}

# --- External DNS ---
variable "enable_external_dns" {
  description = "Install External DNS (auto-manages Route 53 records for services)."
  type        = bool
  default     = false
}

variable "external_dns_role_arn" {
  description = "IRSA role ARN for the external-dns service account."
  type        = string
  default     = ""
}

# --- Metrics Server ---
variable "enable_metrics_server" {
  description = "Install Metrics Server (powers HPA autoscaling and `kubectl top`)."
  type        = bool
  default     = true
}
