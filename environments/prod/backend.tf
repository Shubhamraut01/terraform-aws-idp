###############################################################################
# REMOTE STATE BACKEND — prod.
# Same bucket as the other environments; a different `key` keeps prod state
# isolated. Fill in the bucket name from the `bootstrap` output.
###############################################################################

terraform {
  backend "s3" {
    bucket         = "idp-tfstate-CHANGE_ME" # ← from `bootstrap` output state_bucket_name
    key            = "prod/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "idp-tflocks"
    encrypt        = true
  }
}
