###############################################################################
# REMOTE STATE BACKEND — staging.
###############################################################################

terraform {
  backend "s3" {
    bucket         = "idp-tfstate-CHANGE_ME" # ← from `bootstrap` output state_bucket_name
    key            = "staging/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "idp-tflocks"
    encrypt        = true
  }
}
