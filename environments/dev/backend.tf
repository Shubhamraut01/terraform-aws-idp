###############################################################################
# REMOTE STATE BACKEND.
#
# State for the dev environment lives in the S3 bucket + DynamoDB lock table
# created by `bootstrap/`. Run `terraform -chdir=bootstrap output` to get the
# exact names, then fill them in below (or pass with -backend-config).
#
# NOTE: backend blocks cannot use variables — the values must be literal. That's
# why we copy them from the bootstrap output. The `key` is what makes each
# environment's state separate within the same bucket.
###############################################################################

terraform {
  backend "s3" {
    bucket         = "idp-tfstate-CHANGE_ME" # ← from `bootstrap` output state_bucket_name
    key            = "dev/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "idp-tflocks"
    encrypt        = true
  }
}
