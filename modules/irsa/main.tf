###############################################################################
# IRSA MODULE — IAM Roles for Service Accounts.
#
# This is the elegant way to give a Kubernetes pod AWS permissions. Instead of
# granting the whole EC2 node broad access (which every pod then inherits), we
# create an IAM role that ONLY a specific service account, in a specific
# namespace, in a specific cluster, can assume. Least privilege, per workload.
#
# The trust policy below is the magic: it says "allow this role to be assumed
# via web identity, but ONLY when the OIDC token's subject matches exactly
# system:serviceaccount:<namespace>:<service_account_name>".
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

locals {
  tags = merge(var.tags, { Module = "irsa" })
}

data "aws_iam_policy_document" "assume" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]
    effect  = "Allow"

    principals {
      type        = "Federated"
      identifiers = [var.oidc_provider_arn]
    }

    # Bind the role to ONE service account in ONE namespace. This is what makes
    # IRSA least-privilege: no other pod can assume it.
    condition {
      test     = "StringEquals"
      variable = "${var.oidc_provider_url}:sub"
      values   = ["system:serviceaccount:${var.namespace}:${var.service_account_name}"]
    }

    condition {
      test     = "StringEquals"
      variable = "${var.oidc_provider_url}:aud"
      values   = ["sts.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "this" {
  name               = var.role_name
  assume_role_policy = data.aws_iam_policy_document.assume.json
  tags               = local.tags
}

# Attach any pre-existing managed/customer policies.
resource "aws_iam_role_policy_attachment" "managed" {
  for_each   = toset(var.policy_arns)
  role       = aws_iam_role.this.name
  policy_arn = each.value
}

# Optionally attach a custom inline policy for tightly-scoped permissions.
resource "aws_iam_role_policy" "inline" {
  count  = var.inline_policy_json == null ? 0 : 1
  name   = "${var.role_name}-inline"
  role   = aws_iam_role.this.id
  policy = var.inline_policy_json
}
