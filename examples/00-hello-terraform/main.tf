###############################################################################
# 👶 HELLO, TERRAFORM
#
# This is the smallest useful Terraform configuration. If you read nothing else
# in this repo, read this file — the comments explain every single line.
#
# What it does: creates one private, encrypted S3 bucket. That's it. S3 buckets
# are essentially free when empty, so this is a safe place to learn the workflow:
#
#     terraform init      # download the AWS provider plugin
#     terraform plan      # preview: "I will CREATE one bucket"  (nothing happens yet)
#     terraform apply     # actually create it (type "yes")
#     terraform destroy   # delete it again
#
# Prerequisite: AWS credentials configured (run `aws configure` or use SSO).
###############################################################################


# -----------------------------------------------------------------------------
# 1. Terraform settings: which version, and which providers (plugins) we need.
#    A "provider" is the plugin that knows how to talk to an API — here, AWS.
# -----------------------------------------------------------------------------
terraform {
  required_version = ">= 1.5"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0" # any 5.x version, but not 6.0 (which may break things)
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.0"
    }
  }
}


# -----------------------------------------------------------------------------
# 2. Configure the AWS provider. `region` is where resources will be created.
# -----------------------------------------------------------------------------
provider "aws" {
  region = var.region
}


# -----------------------------------------------------------------------------
# 3. A VARIABLE = an input. Variables make code reusable instead of hard-coded.
#    Override on the CLI:  terraform apply -var="project_name=my-cool-app"
# -----------------------------------------------------------------------------
variable "region" {
  description = "AWS region to deploy into."
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "A name used to label the bucket. Try changing it and re-running plan!"
  type        = string
  default     = "hello-terraform"
}


# -----------------------------------------------------------------------------
# 4. S3 bucket names must be globally unique across ALL of AWS. We append a
#    random suffix so your apply doesn't collide with someone else's bucket.
#    This is also a tiny lesson: resources can depend on other resources.
# -----------------------------------------------------------------------------
resource "random_id" "suffix" {
  byte_length = 4
}


# -----------------------------------------------------------------------------
# 5. THE RESOURCE. This is the actual thing we're creating.
#    Type = "aws_s3_bucket", local name = "demo" (used to reference it below).
# -----------------------------------------------------------------------------
resource "aws_s3_bucket" "demo" {
  # Reference another resource's attribute with: <type>.<name>.<attribute>
  bucket = "${var.project_name}-${random_id.suffix.hex}"

  # Tags are key/value labels — invaluable for cost tracking and organization.
  tags = {
    Project   = var.project_name
    ManagedBy = "Terraform"
    Purpose   = "Learning"
  }
}


# -----------------------------------------------------------------------------
# 6. Good practice: block all public access (secure by default).
#    Notice this resource REFERENCES the bucket above — Terraform automatically
#    knows to create the bucket first. You never specify ordering; it infers it.
# -----------------------------------------------------------------------------
resource "aws_s3_bucket_public_access_block" "demo" {
  bucket = aws_s3_bucket.demo.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}


# -----------------------------------------------------------------------------
# 7. Encrypt everything at rest. Another secure-by-default touch.
# -----------------------------------------------------------------------------
resource "aws_s3_bucket_server_side_encryption_configuration" "demo" {
  bucket = aws_s3_bucket.demo.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}


# -----------------------------------------------------------------------------
# 8. An OUTPUT = a value surfaced after apply. Run `terraform output` to see it.
# -----------------------------------------------------------------------------
output "bucket_name" {
  description = "The globally-unique name of the bucket we created."
  value       = aws_s3_bucket.demo.bucket
}

output "bucket_arn" {
  description = "The bucket's ARN (Amazon Resource Name — its unique cloud ID)."
  value       = aws_s3_bucket.demo.arn
}
