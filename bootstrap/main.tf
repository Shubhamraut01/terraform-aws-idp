###############################################################################
# BOOTSTRAP — the foundation everything else stands on.
#
# Chicken-and-egg problem: every environment in this repo stores its Terraform
# state in a remote S3 backend. But that S3 bucket has to exist BEFORE you can
# use it as a backend. So this one config creates the backend itself, using
# LOCAL state (note: there is intentionally no backend block here).
#
# Run this ONCE per AWS account:
#     terraform init && terraform apply
#
# It creates:
#   1. An S3 bucket for remote state (versioned + encrypted + locked down).
#   2. A DynamoDB table for state locking (prevents concurrent applies).
#   3. A GitHub Actions OIDC identity provider + IAM role, so CI can deploy
#      WITHOUT any long-lived AWS access keys stored as secrets.
###############################################################################

terraform {
  required_version = ">= 1.5"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.region

  default_tags {
    tags = {
      ManagedBy = "Terraform"
      Component = "bootstrap"
      Repo      = var.github_repo
    }
  }
}

data "aws_caller_identity" "current" {}

locals {
  state_bucket_name = coalesce(
    var.state_bucket_name,
    "${var.project}-tfstate-${data.aws_caller_identity.current.account_id}"
  )
}

# -----------------------------------------------------------------------------
# 1. S3 bucket for Terraform remote state.
# -----------------------------------------------------------------------------
resource "aws_s3_bucket" "state" {
  bucket = local.state_bucket_name

  # Guard rail: refuse to destroy the bucket holding all your state. Remove this
  # only when you truly mean to tear the whole account down.
  lifecycle {
    prevent_destroy = true
  }
}

# Keep every version of the state file, so a bad apply can always be recovered.
resource "aws_s3_bucket_versioning" "state" {
  bucket = aws_s3_bucket.state.id
  versioning_configuration {
    status = "Enabled"
  }
}

# Encrypt state at rest (it can contain secrets in plaintext).
resource "aws_s3_bucket_server_side_encryption_configuration" "state" {
  bucket = aws_s3_bucket.state.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "aws:kms"
    }
    bucket_key_enabled = true
  }
}

# State is sensitive — block all public access, no exceptions.
resource "aws_s3_bucket_public_access_block" "state" {
  bucket                  = aws_s3_bucket.state.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# -----------------------------------------------------------------------------
# 2. DynamoDB table for state locking.
#    Terraform writes a lock item here during apply so two people/CI jobs can't
#    mutate the same state simultaneously and corrupt it.
# -----------------------------------------------------------------------------
resource "aws_dynamodb_table" "locks" {
  name         = "${var.project}-tflocks"
  billing_mode = "PAY_PER_REQUEST" # no capacity to manage; pennies at this scale
  hash_key     = "LockID"

  attribute {
    name = "LockID"
    type = "S"
  }
}

# -----------------------------------------------------------------------------
# 3. GitHub Actions OIDC — keyless CI authentication.
#    Instead of storing AWS access keys as GitHub secrets (which can leak), we
#    trust GitHub's OIDC token. CI exchanges a short-lived token for temporary
#    AWS credentials scoped to a specific repo. Best practice, no static secrets.
# -----------------------------------------------------------------------------
resource "aws_iam_openid_connect_provider" "github" {
  count = var.enable_github_oidc ? 1 : 0

  url             = "https://token.actions.githubusercontent.com"
  client_id_list  = ["sts.amazonaws.com"]
  thumbprint_list = ["6938fd4d98bab03faadb97b34396831e3780aea1"]
}

data "aws_iam_policy_document" "github_assume" {
  count = var.enable_github_oidc ? 1 : 0

  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]
    effect  = "Allow"

    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.github[0].arn]
    }

    # Only tokens whose audience is STS may assume the role.
    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    # Crucially: lock the role to THIS repo, so no other repo can assume it.
    condition {
      test     = "StringLike"
      variable = "token.actions.githubusercontent.com:sub"
      values   = ["repo:${var.github_repo}:*"]
    }
  }
}

resource "aws_iam_role" "github_actions" {
  count = var.enable_github_oidc ? 1 : 0

  name               = "${var.project}-github-actions"
  assume_role_policy = data.aws_iam_policy_document.github_assume[0].json
  description        = "Role assumed by GitHub Actions via OIDC to run Terraform."
}

# For a learning/demo repo we attach a broad managed policy. In a real
# organization you would scope this down to exactly the actions CI needs.
resource "aws_iam_role_policy_attachment" "github_actions_admin" {
  count = var.enable_github_oidc ? 1 : 0

  role       = aws_iam_role.github_actions[0].name
  policy_arn = "arn:aws:iam::aws:policy/PowerUserAccess"
}
