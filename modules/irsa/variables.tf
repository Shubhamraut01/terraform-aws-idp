# ---- INPUTS ---------------------------------------------------------------

variable "role_name" {
  description = "Name for the IAM role."
  type        = string
}

variable "oidc_provider_arn" {
  description = "ARN of the cluster's IAM OIDC provider (from the eks module)."
  type        = string
}

variable "oidc_provider_url" {
  description = "URL of the cluster's OIDC provider, WITHOUT https:// (from the eks module)."
  type        = string
}

variable "namespace" {
  description = "Kubernetes namespace of the service account that may assume this role."
  type        = string
}

variable "service_account_name" {
  description = "Name of the Kubernetes service account that may assume this role."
  type        = string
}

variable "policy_arns" {
  description = "List of existing IAM policy ARNs to attach to the role."
  type        = list(string)
  default     = []
}

variable "inline_policy_json" {
  description = "Optional inline IAM policy (JSON) for custom, least-privilege permissions."
  type        = string
  default     = null
}

variable "tags" {
  description = "Additional tags."
  type        = map(string)
  default     = {}
}
