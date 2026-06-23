output "state_bucket_name" {
  description = "Name of the S3 bucket holding remote state. Plug this into each environment's backend.tf."
  value       = aws_s3_bucket.state.id
}

output "lock_table_name" {
  description = "Name of the DynamoDB table used for state locking."
  value       = aws_dynamodb_table.locks.name
}

output "region" {
  description = "Region the backend lives in."
  value       = var.region
}

output "github_actions_role_arn" {
  description = "ARN of the IAM role GitHub Actions assumes via OIDC. Set as the AWS_ROLE_ARN secret/variable in the repo."
  value       = try(aws_iam_role.github_actions[0].arn, null)
}

output "backend_config_snippet" {
  description = "Copy-paste backend block for an environment. Just change the 'key' per environment."
  value       = <<-EOT
    terraform {
      backend "s3" {
        bucket         = "${aws_s3_bucket.state.id}"
        key            = "ENVIRONMENT/terraform.tfstate"   # e.g. dev/terraform.tfstate
        region         = "${var.region}"
        dynamodb_table = "${aws_dynamodb_table.locks.name}"
        encrypt        = true
      }
    }
  EOT
}
