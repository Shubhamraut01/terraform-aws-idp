# ---- INPUTS (the module's public API) -------------------------------------
# Read this file first to understand how to use the module.

variable "name" {
  description = "Name prefix for all network resources (usually the environment, e.g. 'dev')."
  type        = string
}

variable "cidr_block" {
  description = "The IPv4 CIDR range for the VPC, e.g. '10.0.0.0/16' (~65k addresses)."
  type        = string
  default     = "10.0.0.0/16"

  validation {
    condition     = can(cidrhost(var.cidr_block, 0))
    error_message = "cidr_block must be a valid IPv4 CIDR, e.g. 10.0.0.0/16."
  }
}

variable "availability_zone_count" {
  description = "How many AZs to spread subnets across (2 = HA, costs more NATs unless single_nat_gateway)."
  type        = number
  default     = 2

  validation {
    condition     = var.availability_zone_count >= 1 && var.availability_zone_count <= 4
    error_message = "availability_zone_count must be between 1 and 4."
  }
}

variable "single_nat_gateway" {
  description = "Use ONE shared NAT gateway instead of one per AZ. Cheaper (good for dev), but a single point of failure."
  type        = bool
  default     = true
}

variable "enable_flow_logs" {
  description = "Send VPC flow logs to CloudWatch for network auditing."
  type        = bool
  default     = true
}

variable "tags" {
  description = "Additional tags applied to every resource."
  type        = map(string)
  default     = {}
}
