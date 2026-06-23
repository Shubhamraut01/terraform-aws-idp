# ---- INPUTS ---------------------------------------------------------------

variable "cluster_name" {
  description = "Name of the EKS cluster."
  type        = string
}

variable "kubernetes_version" {
  description = "Kubernetes minor version for the control plane, e.g. '1.30'."
  type        = string
  default     = "1.30"
}

variable "subnet_ids" {
  description = "Subnet IDs to run the cluster/nodes in. Use private subnets from the vpc module."
  type        = list(string)
}

variable "endpoint_public_access" {
  description = "Allow reaching the Kubernetes API over the public internet (convenient for demos)."
  type        = bool
  default     = true
}

variable "public_access_cidrs" {
  description = "CIDRs allowed to reach the public API endpoint. Restrict this in production!"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "node_instance_types" {
  description = "EC2 instance types for the managed node group."
  type        = list(string)
  default     = ["t3.medium"]
}

variable "node_desired_size" {
  description = "Desired number of worker nodes."
  type        = number
  default     = 2
}

variable "node_min_size" {
  description = "Minimum number of worker nodes (autoscaling floor)."
  type        = number
  default     = 1
}

variable "node_max_size" {
  description = "Maximum number of worker nodes (autoscaling ceiling)."
  type        = number
  default     = 4
}

variable "node_capacity_type" {
  description = "ON_DEMAND for reliability, or SPOT for big cost savings on interruptible workloads."
  type        = string
  default     = "ON_DEMAND"

  validation {
    condition     = contains(["ON_DEMAND", "SPOT"], var.node_capacity_type)
    error_message = "node_capacity_type must be ON_DEMAND or SPOT."
  }
}

variable "tags" {
  description = "Additional tags applied to all resources."
  type        = map(string)
  default     = {}
}
