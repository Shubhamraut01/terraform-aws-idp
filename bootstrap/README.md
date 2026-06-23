# 🥾 bootstrap

Creates the **foundation** that every environment depends on. Run this **once per AWS account**,
before any environment.

## What it creates

| Resource | Why |
|---|---|
| S3 bucket | Stores Terraform remote state (versioned + KMS-encrypted + private) |
| DynamoDB table | State **locking** — stops two applies from corrupting state |
| GitHub OIDC provider + IAM role | Lets CI deploy with **no long-lived AWS keys** |

## The chicken-and-egg

This config has **no `backend` block** — it uses *local* state. That's deliberate: it's creating
the very bucket that remote state would live in, so the bucket can't exist yet. After this runs
once, every other config (`environments/*`) uses the S3 backend it created.

## Usage

```bash
terraform init
terraform apply -var="github_repo=YOUR_GH_USER/YOUR_REPO"

terraform output backend_config_snippet   # paste into each environment's backend.tf
terraform output github_actions_role_arn  # set as repo variable AWS_ROLE_ARN for CI
```

## Notes

- The state bucket has `prevent_destroy = true` so a stray `terraform destroy` can't wipe all your
  state. Remove that lifecycle block intentionally if you ever truly want it gone.
- The CI role uses `PowerUserAccess` for simplicity in a demo. In production, scope it to exactly
  the actions your pipeline needs (least privilege).
- Set `enable_github_oidc = false` if you only want the state backend and not the CI role.
