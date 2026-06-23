# ---- INPUTS for the dev environment ---------------------------------------
# Values live in terraform.tfvars. dev is tuned to be cheap and simple.

variable "project" {
  description = "Project name (used for tagging and resource prefixes)."
  type        = string
  default     = "idp"
}

variable "environment" {
  description = "Environment name."
  type        = string
  default     = "dev"
}

variable "region" {
  description = "AWS region."
  type        = string
  default     = "us-east-1"
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC."
  type        = string
  default     = "10.0.0.0/16"
}

variable "availability_zone_count" {
  description = "Number of AZs to span."
  type        = number
  default     = 2
}

variable "kubernetes_version" {
  description = "EKS Kubernetes version."
  type        = string
  default     = "1.30"
}

variable "node_instance_types" {
  description = "Worker node instance types."
  type        = list(string)
  default     = ["t3.medium"]
}

variable "node_desired_size" {
  description = "Desired worker node count."
  type        = number
  default     = 2
}

variable "node_max_size" {
  description = "Maximum worker node count (autoscaling ceiling)."
  type        = number
  default     = 4
}

variable "single_nat_gateway" {
  description = "Use one shared NAT gateway (cheap, dev) vs one per AZ (resilient, prod)."
  type        = bool
  default     = true
}

variable "db_instance_class" {
  description = "RDS instance size."
  type        = string
  default     = "db.t3.micro"
}

variable "db_multi_az" {
  description = "Run RDS with a multi-AZ standby (prod) or single-AZ (dev)."
  type        = bool
  default     = false
}

variable "db_deletion_protection" {
  description = "Protect RDS from accidental deletion (prod: true)."
  type        = bool
  default     = false
}
