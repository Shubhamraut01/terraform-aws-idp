<div align="center">

# 🏗️ Terraform Internal Developer Platform (IDP)

**A production-grade, fully-deployable internal developer platform on AWS — built entirely with Terraform, and structured to *teach* you Infrastructure as Code from the ground up.**

[![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.5-7B42BC?logo=terraform&logoColor=white)](https://www.terraform.io/)
[![AWS](https://img.shields.io/badge/AWS-Provider%20~%3E5.0-FF9900?logo=amazonaws&logoColor=white)](https://registry.terraform.io/providers/hashicorp/aws/latest)
[![CI](https://img.shields.io/badge/CI-fmt%20%7C%20validate%20%7C%20tflint%20%7C%20checkov-success?logo=githubactions&logoColor=white)](.github/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

*Not just another "look at my Terraform" repo. This is a guided curriculum disguised as a real platform.*

</div>

---

## 📖 What is this?

This repository builds a complete **Internal Developer Platform** on AWS using Terraform:
a networked VPC, a Kubernetes (EKS) cluster, managed databases, secure pod-level identity,
and a GitOps + observability toolchain — all reproducible from a single `git clone`.

But the *real* goal is **learning**. Every module is heavily commented, every concept has a
doc, and the repo is laid out as a progression: from a 10-line "hello world" you can apply in
two minutes, all the way up to a multi-environment platform that mirrors what real platform
teams run in production.

> **Who is this for?**
> - 🌱 **Beginners** who want to learn Terraform with real, working examples — start at [`examples/00-hello-terraform`](examples/00-hello-terraform).
> - 🚀 **Engineers** preparing for a platform / DevOps / SRE role who want a portfolio piece.
> - 🏢 **Teams** who want a reference architecture for how to structure Terraform at scale.

---

## 💡 Why Infrastructure as Code? (The 60-second pitch)

Imagine you set up cloud infrastructure by clicking around a web console. Now answer these:

| Question | Click-ops 😰 | Infrastructure as Code 😎 |
|---|---|---|
| "What exactly is running in prod?" | *Open 12 console tabs and guess* | `git clone` — it's all in code |
| "Can you rebuild this in another region?" | *Days of manual clicking, errors likely* | Change one variable, `terraform apply` |
| "Who changed the firewall on Tuesday?" | *Check CloudTrail, cross fingers* | `git blame` — name, date, reason, review |
| "Spin up an identical staging env." | *Pray it matches prod* | Same modules, different `.tfvars` |
| "Tear it all down to save money." | *Hunt every resource manually* | `terraform destroy` |

**That's the value of IaC**: your infrastructure becomes *versioned, reviewable, reproducible,
and self-documenting*. This repo is a living demonstration of every one of those properties.

👉 The full story, with concrete examples, is in [`docs/01-why-iac.md`](docs/01-why-iac.md).

---

## 🗺️ Architecture

```mermaid
graph TB
    subgraph GitOps["🔁 GitOps + CI/CD"]
        GH["GitHub Repo<br/>(this code)"]
        ACT["GitHub Actions<br/>OIDC, no static keys"]
    end

    subgraph AWS["☁️ AWS Account"]
        subgraph NET["VPC — modules/vpc"]
            PUB["Public Subnets<br/>NAT, ALB"]
            PRIV["Private Subnets<br/>workloads + data"]
        end

        subgraph EKS["EKS Cluster — modules/eks"]
            CP["Control Plane"]
            NG["Managed Node Groups<br/>(autoscaling)"]
            subgraph ADDONS["Platform Add-ons — modules/platform-addons"]
                ARGO["Argo CD<br/>(GitOps)"]
                LB["AWS Load Balancer Controller"]
                EXTDNS["External DNS"]
                METRICS["Metrics Server"]
            end
        end

        RDS["RDS PostgreSQL<br/>modules/rds (private)"]
        IRSA["IAM Roles for<br/>Service Accounts<br/>modules/irsa"]
    end

    STATE["S3 + DynamoDB<br/>remote state — bootstrap/"]

    GH --> ACT
    ACT -->|terraform apply| AWS
    ACT -.->|reads/writes| STATE
    NG --> PRIV
    ADDONS --> NG
    IRSA -.->|scoped AWS perms| ADDONS
    NG -->|private connection| RDS
    PUB --> PRIV
```

A plain-English walkthrough of every box lives in [`docs/03-architecture.md`](docs/03-architecture.md).

---

## 📂 Repository structure

```text
.
├── examples/
│   └── 00-hello-terraform/   # 👶 Start here. A safe, ~free, 2-minute first apply.
├── bootstrap/                # 🥾 Run ONCE: creates the S3/DynamoDB remote state backend
│                             #    + the GitHub Actions OIDC role (no long-lived AWS keys!).
├── modules/                  # 🧩 Reusable building blocks (the "library").
│   ├── vpc/                  #    Network: subnets, routing, NAT, flow logs.
│   ├── eks/                  #    Kubernetes cluster + autoscaling node groups + OIDC.
│   ├── irsa/                 #    IAM Roles for Service Accounts (pod-scoped AWS perms).
│   ├── rds/                  #    Managed PostgreSQL, encrypted, in private subnets.
│   └── platform-addons/      #    Argo CD, LB controller, external-dns via Helm.
├── environments/             # 🌍 Composition: wires modules together per environment.
│   ├── dev/
│   ├── staging/
│   └── prod/
├── docs/                     # 📚 The curriculum. Read these in order.
├── .github/workflows/        # 🤖 CI: fmt, validate, tflint, checkov, plan-on-PR.
└── Makefile                  # 🛠️ Friendly shortcuts: `make help`
```

Why this layout (modules vs. environments) is a deliberate, battle-tested pattern —
explained in [`docs/02-terraform-concepts.md`](docs/02-terraform-concepts.md#structuring-a-real-project).

---

## 🚀 Quickstart

### Option A — Learn the basics first (recommended, ~free)

```bash
cd examples/00-hello-terraform
terraform init
terraform plan      # see what WOULD happen — no changes made
terraform apply     # creates a single S3 bucket; read the comments as you go
terraform destroy   # clean up
```

### Option B — Deploy the full platform

> ⚠️ **This creates real, billable AWS resources** (EKS + NAT Gateways + RDS).
> Ballpark **~$5–8/day** if left running. Always `terraform destroy` when done.
> See the cost breakdown in [`docs/03-architecture.md`](docs/03-architecture.md#-cost).

```bash
# 0. Authenticate to AWS (e.g. `aws configure` or SSO).

# 1. Create the remote state backend + CI role (one time, per AWS account).
cd bootstrap && terraform init && terraform apply

# 2. Deploy the dev environment.
cd ../environments/dev
terraform init      # uses the S3 backend created in step 1
terraform plan
terraform apply

# 3. When you're done — IMPORTANT — tear it down.
terraform destroy
```

`make help` lists every shortcut (fmt, validate, lint, security scan, plan, apply).

---

## 📚 The learning path

Read the docs in order — each builds on the last:

1. **[Why IaC?](docs/01-why-iac.md)** — the problem IaC solves, with before/after stories.
2. **[Terraform concepts](docs/02-terraform-concepts.md)** — providers, state, resources, variables, modules, and *why state is the whole ballgame*.
3. **[Architecture](docs/03-architecture.md)** — what this platform actually builds, and why each piece exists.
4. **[Guided tour](docs/04-learning-path.md)** — a file-by-file reading order so you understand the codebase, not just copy it.
5. **[Runbook](docs/runbook.md)** — day-2 operations: upgrades, scaling, troubleshooting, teardown.

---

## ✨ What this repo demonstrates (the flex 💪)

- **Remote state done right** — S3 backend + DynamoDB state locking, bootstrapped in code.
- **Zero long-lived cloud credentials in CI** — GitHub Actions authenticates via OIDC.
- **Reusable, versionable modules** — not copy-paste, a real internal module library.
- **Multi-environment** without duplication — dev/staging/prod share modules, differ by inputs.
- **Security & policy as code** — `tflint`, `checkov`, encrypted state, least-privilege IAM, IRSA.
- **GitOps-ready Kubernetes** — Argo CD bootstrapped by Terraform, then apps deploy themselves.
- **Documented for humans** — every concept explained, every decision justified.

---

## 🤝 Contributing & learning out loud

Found this useful? A ⭐ helps others discover it. Spotted a bug or have a question?
Open an issue — teaching is a two-way street, and great questions improve the docs for everyone.

## 📜 License

[MIT](LICENSE) — use it, fork it, learn from it, ship it.
