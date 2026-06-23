# 👶 Hello, Terraform

The smallest useful Terraform config in this repo. It creates a single private, encrypted S3
bucket — a safe, ~free place to learn the core workflow.

## Run it

```bash
terraform init      # download the AWS provider
terraform plan      # preview the change — nothing is created yet
terraform apply     # create the bucket (type "yes")
terraform output    # see the bucket name
terraform destroy   # delete it
```

## Things to try

- Change `project_name` (in [`main.tf`](main.tf) or with `-var`) and run `plan` again — watch
  Terraform compute a diff.
- Run `apply` twice in a row — the second time does nothing, because reality already matches your
  code. That's **declarative + idempotent** infrastructure.
- Open `terraform.tfstate` after applying — that's the **state file** ([why it matters](../../docs/02-terraform-concepts.md#-state--the-most-important-concept)).

Everything here is explained line-by-line in the comments of [`main.tf`](main.tf).

➡️ Next, follow the [guided tour](../../docs/04-learning-path.md).
