# 02 · Terraform concepts

> **Goal:** understand the vocabulary and the mental model. We'll cover providers, resources,
> variables, outputs, modules, and the single most important concept — **state**.

---

## The HCL language

Terraform code is written in **HCL** (HashiCorp Configuration Language) in `.tf` files. It looks
like this:

```hcl
resource "aws_s3_bucket" "logs" {
  bucket = "my-app-logs"
}
```

The pattern is always `block_type "label" "name" { arguments }`. You don't run the files
top-to-bottom like a script — Terraform reads *all* `.tf` files in a directory, builds a
dependency graph, and figures out the order itself.

---

## Providers

A **provider** is a plugin that knows how to talk to an API — AWS, Google Cloud, GitHub,
Kubernetes, etc. You declare which ones you need and pin their versions:

```hcl
terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"   # accept 5.x, but not 6.0 (avoids surprise breakage)
    }
  }
}

provider "aws" {
  region = "us-east-1"
}
```

> **Why pin versions?** Providers release breaking changes. Pinning means your code keeps
> working tomorrow. The `~> 5.0` syntax is called a "pessimistic constraint."

---

## Resources

A **resource** is a single piece of infrastructure — a VPC, a database, a DNS record. This is
the heart of Terraform:

```hcl
resource "aws_db_instance" "main" {
  identifier        = "app-db"
  engine            = "postgres"
  instance_class    = "db.t3.micro"
  allocated_storage = 20
}
```

`aws_db_instance` is the *type* (defined by the provider). `main` is the *local name* you use to
reference it elsewhere as `aws_db_instance.main.endpoint`.

### Data sources
A **data source** *reads* existing infrastructure instead of creating it — e.g. "look up the
latest Amazon Linux AMI" or "what's my current AWS account ID":

```hcl
data "aws_caller_identity" "current" {}
# now usable as data.aws_caller_identity.current.account_id
```

---

## Variables and outputs

**Variables** are the inputs — they make code reusable instead of hard-coded:

```hcl
variable "environment" {
  description = "Deployment environment (dev/staging/prod)"
  type        = string
  default     = "dev"
}
```

**Outputs** are the return values — useful info surfaced after apply, and the way modules pass
data to each other:

```hcl
output "db_endpoint" {
  description = "Connection endpoint for the database"
  value       = aws_db_instance.main.endpoint
}
```

**Locals** are computed intermediate values — like variables, but derived in code:

```hcl
locals {
  name_prefix = "${var.project}-${var.environment}"
}
```

---

## Modules — the key to scaling

A **module** is just a directory of `.tf` files you can reuse. The directory you run
`terraform apply` in is the *root module*; any module it calls is a *child module*.

```hcl
module "vpc" {
  source = "../../modules/vpc"   # reuse our network building block

  name = "dev"
  cidr = "10.0.0.0/16"
}

# reference its outputs:
module.vpc.private_subnet_ids
```

Modules let you write a building block *once* (e.g. "a properly-configured VPC") and use it in
dev, staging, and prod — guaranteeing they're consistent. **This is how you avoid copy-paste and
configuration drift across environments.** This repo's `modules/` directory is exactly this idea.

---

## 🌟 State — the most important concept

Here's the thing most tutorials gloss over. Terraform needs to remember **what it created**, so
that next time it can tell the difference between "create new," "update existing," and "delete."
It stores this memory in a **state file** (`terraform.tfstate`), a JSON map between your code and
real-world resource IDs.

```
your code  ⇄  STATE  ⇄  real cloud resources
```

When you run `apply`, Terraform:
1. Reads your code (desired state).
2. Reads the state file (what it thinks exists).
3. *Refreshes* against the real cloud (what actually exists).
4. Computes a **plan** — the diff — and shows it to you.
5. Makes reality match.

### Why state matters so much
- **Without state**, Terraform couldn't know that the database in your code is the *same*
  database already running — it'd try to create a second one.
- **State can contain secrets** (e.g. an initial DB password) in plaintext. → never commit it to Git.
- **Two people applying at once** can corrupt state. → you need *locking*.

### Remote state (what real teams do)
Instead of a local file, teams store state in a shared **remote backend** — for AWS, an **S3
bucket** (with versioning + encryption) plus a **DynamoDB table** for locking:

```hcl
terraform {
  backend "s3" {
    bucket         = "my-terraform-state"
    key            = "dev/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "my-terraform-locks"  # prevents two applies clashing
    encrypt        = true
  }
}
```

This is exactly what [`bootstrap/`](../bootstrap) creates, and what every environment in this
repo uses. **Bootstrapping the backend in code is itself a great IaC lesson** — even your state
storage is managed as code.

---

## The core workflow

```bash
terraform init      # download providers, configure the backend
terraform plan      # preview changes — READ THIS CAREFULLY, it's your safety net
terraform apply     # make the changes (asks for confirmation)
terraform destroy   # delete everything this config manages
```

`plan` is your superpower: it tells you *exactly* what will be created (+), changed (~), or
destroyed (-) **before** anything happens. Code review of a `plan` is how teams ship infra safely.

---

## <a name="structuring-a-real-project"></a>Structuring a real project

A beginner puts everything in one folder. A real project separates **reusable logic** from
**specific deployments**:

```
modules/        # the "how" — reusable building blocks (a VPC, a cluster). No hard-coded values.
environments/   # the "what" — dev/staging/prod, each just wiring modules with different inputs.
```

This way prod and staging use the *identical* VPC module, differing only in a CIDR range or
instance size passed as variables. Consistency by construction. This repo is laid out exactly
this way — see [`modules/`](../modules) and [`environments/`](../environments).

---

## ✅ Key takeaways

- **Providers** talk to APIs; **resources** are the things you create; **data sources** read what exists.
- **Variables/outputs/locals** make code reusable and composable.
- **Modules** are reusable directories — the key to consistency across environments.
- **State** is Terraform's memory; **remote state + locking** is non-negotiable for teams.
- **`plan` before `apply`**, always.

➡️ **Next:** [`03-architecture.md`](03-architecture.md) — what this platform actually builds, piece by piece.
