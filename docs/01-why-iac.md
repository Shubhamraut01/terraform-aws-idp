# 01 · Why Infrastructure as Code?

> **Goal of this doc:** by the end you'll understand *why* IaC exists, what problems it
> solves, and why it changed how the industry runs infrastructure. No prior Terraform needed.

---

## The world before IaC: "click-ops"

Picture launching an application the old way. You log into the AWS Console and start clicking:

1. Create a network (VPC), pick IP ranges, create subnets.
2. Create a database, choose a size, set a password.
3. Launch some servers, attach them to the network.
4. Configure a load balancer, security groups, DNS...

It works! The app is live. 🎉 And then reality sets in:

- **Three months later**, nobody remembers exactly what was clicked. The setup lives only in
  one person's memory and a few stale Confluence screenshots.
- **You need a staging environment** that matches production. You click through it again from
  memory. It's *almost* the same — but a slightly different security group causes a bug that
  takes two days to find.
- **An auditor asks** "who opened port 22 to the internet, and when?" Nobody knows.
- **The person who built it leaves the company.** The knowledge leaves with them.
- **A region goes down** and you need to rebuild elsewhere — fast. You can't.

Every one of these is a *real, expensive* problem. They share one root cause: **the
infrastructure exists, but the *intent* behind it was never written down in an executable form.**

---

## The core idea of IaC

> **Infrastructure as Code means describing your infrastructure in text files, and letting a
> tool make reality match that description.**

Instead of clicking "Create Database," you write:

```hcl
resource "aws_db_instance" "main" {
  engine         = "postgres"
  instance_class = "db.t3.micro"
  allocated_storage = 20
  storage_encrypted = true
}
```

Then you run `terraform apply`. Terraform looks at what *should* exist (your code) versus what
*does* exist (reality), and makes the smallest set of changes to reconcile them.

This single shift — **declaring desired state in code** — unlocks everything below.

---

## What IaC gives you

### 1. Reproducibility
The same code produces the same infrastructure, every time. Spin up an identical environment in
a new region or account by changing a variable. No "works on my cloud" drift.

### 2. Version control
Your infrastructure lives in Git. That means:
- **History** — `git log` shows every change ever made.
- **Blame** — `git blame` shows *who* changed a firewall rule, *when*, and *why* (commit msg).
- **Review** — changes go through pull requests. A teammate reviews the *plan* before it touches production.
- **Rollback** — revert a commit to revert infrastructure.

### 3. Self-documentation
The code *is* the documentation, and it can't go stale — because it's what actually runs.
Want to know what's in production? Read the repo.

### 4. Automation & safety
A CI pipeline can run `terraform plan` on every pull request and show *exactly* what will
change before anyone approves it. No more "I thought that change was safe."

### 5. Disaster recovery
`terraform destroy` then `terraform apply` rebuilds everything. Your infrastructure becomes
*cattle, not pets* — replaceable, not precious.

---

## Before / after, concretely

| Task | Click-ops | Infrastructure as Code |
|---|---|---|
| Build a new environment | Hours of manual clicking, error-prone | Copy a `.tfvars` file, `terraform apply` |
| Know what's deployed | Spelunk through consoles | Read the code |
| Change review | "Trust me, it's fine" | PR with a reviewable plan |
| Audit trail | Dig through cloud audit logs | `git log` |
| Onboard a new engineer | Shadow someone for a week | "Here's the repo" |
| Recover from disaster | Panic | `terraform apply` |

---

## "Declarative" vs "imperative" — the mental model that matters

- **Imperative** = you list the *steps*: "create this, then attach that, then open this port."
  A bash script is imperative. If it half-fails, you're in an unknown state.
- **Declarative** = you describe the *end result*: "I want a database, a network, and a server,
  connected like so." Terraform figures out the steps, the order, and what to skip because it
  already exists.

Terraform is **declarative**. You say *what*, not *how*. This is why re-running `apply` when
nothing changed does nothing — reality already matches your declaration.

---

## Where Terraform fits

There are many IaC tools (CloudFormation, Pulumi, Bicep, Ansible). This repo uses **Terraform**
because it's:
- **Cloud-agnostic** — the same tool and language manages AWS, GCP, Azure, Cloudflare, GitHub,
  Datadog, and ~hundreds of other providers.
- **Declarative with a real state model** (the next doc explains why state is everything).
- **The de facto industry standard** for multi-cloud IaC, with the largest ecosystem of modules.

---

## ✅ Key takeaways

- IaC replaces fragile, undocumented manual setup with **versioned, reviewable, reproducible code**.
- The shift is from "do these steps" (imperative) to "this is the desired state" (declarative).
- The payoffs: reproducibility, history, review, documentation, automation, and recoverability.

➡️ **Next:** [`02-terraform-concepts.md`](02-terraform-concepts.md) — the building blocks of Terraform,
and why *state* is the most important concept to understand.
