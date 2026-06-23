variable "region" {
  description = "AWS region for the state backend and CI role."
  type        = string
  default     = "us-east-1"
}

variable "project" {
  description = "Project name, used as a prefix for created resource names."
  type        = string
  default     = "idp"
}

variable "state_bucket_name" {
  description = "Override the auto-generated S3 state bucket name. Leave empty to use '<project>-tfstate-<account_id>'."
  type        = string
  default     = ""
}

variable "enable_github_oidc" {
  description = "Whether to create the GitHub Actions OIDC provider and IAM role for keyless CI."
  type        = bool
  default     = true
}

variable "github_repo" {
  description = "GitHub repository allowed to assume the CI role, in 'owner/name' form."
  type        = string
  default     = "shubhamraut/terraform-idp"
}
