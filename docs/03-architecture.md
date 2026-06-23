# 03 · Architecture

> **Goal:** understand *what* this platform builds and *why* each piece exists. This is the
> "what would I actually run in production" doc.

---

## What is an Internal Developer Platform (IDP)?

An IDP is the paved road a platform team builds so that product engineers can ship software
without becoming cloud experts. Instead of every team reinventing networking, clusters, and
deployment pipelines, the platform provides them as reusable, secure, self-service building
blocks. This repo builds a compact-but-real version of one.

---

## The layers

```mermaid
graph TB
    subgraph L0["Layer 0 — Foundation (bootstrap/)"]
        S3["S3 state bucket<br/>versioned + encrypted"]
        DDB["DynamoDB lock table"]
        OIDC["GitHub OIDC role<br/>(keyless CI)"]
    end
    subgraph L1["Layer 1 — Network (modules/vpc)"]
        VPC["VPC + public/private subnets<br/>NAT, route tables, flow logs"]
    end
    subgraph L2["Layer 2 — Compute (modules/eks + irsa)"]
        EKS["EKS cluster + node groups"]
        IRSA["IAM Roles for Service Accounts"]
    end
    subgraph L3["Layer 3 — Data (modules/rds)"]
        RDS["Encrypted PostgreSQL<br/>in private subnets"]
    end
    subgraph L4["Layer 4 — Platform services (modules/platform-addons)"]
        ARGO["Argo CD (GitOps)"]
        ALB["AWS Load Balancer Controller"]
        DNS["External DNS"]
        MS["Metrics Server"]
    end
    L0 --> L1 --> L2 --> L3
    L2 --> L4
```

Each layer depends on the one below. Terraform's dependency graph handles the ordering
automatically — you never specify "build the VPC first," it infers that from the references.

---

## Layer 0 — Foundation: `bootstrap/`

**Problem it solves:** before you can use remote state, the state storage has to exist. This is
the chicken-and-egg of Terraform. `bootstrap/` solves it by creating, with local state (just
once):

- An **S3 bucket** for state — versioned (so you can recover), encrypted, and public-access-blocked.
- A **DynamoDB table** for state locking — so two engineers (or two CI jobs) can't apply at once
  and corrupt state.
- A **GitHub Actions OIDC provider + IAM role** — so CI can authenticate to AWS **without any
  long-lived access keys**. This is a significant security best practice: no secrets to leak.

> 💡 **Teaching moment:** this is "turtles all the way down" — we even manage our state backend
> as code. You run `bootstrap/` once per AWS account, then every other config uses the S3 backend.

---

## Layer 1 — Network: `modules/vpc`

Every cloud workload needs a network. The VPC module creates:

- A **VPC** with a configurable CIDR block (its private IP range).
- **Public subnets** — for internet-facing things (load balancers, NAT gateways).
- **Private subnets** — for workloads and databases that should *never* be directly reachable
  from the internet (defense in depth).
- **NAT gateways** — let private resources make *outbound* connections (pull images, call APIs)
  without being *inbound*-reachable.
- **Route tables, an internet gateway, and VPC flow logs** for network audit.

Subnets are spread across multiple **Availability Zones** for high availability — if one AZ
fails, the others keep serving.

---

## Layer 2 — Compute: `modules/eks` + `modules/irsa`

**EKS** (Elastic Kubernetes Service) is AWS's managed Kubernetes. Kubernetes is the industry
standard for running containerized applications. The module provisions:

- The **control plane** (managed by AWS).
- **Managed node groups** — the EC2 worker machines, with autoscaling.
- An **OIDC identity provider** for the cluster — the foundation for IRSA (below).

**IRSA** (IAM Roles for Service Accounts) is the elegant bit. Normally you'd give a whole worker
node broad AWS permissions, which every pod on it then inherits — too much. IRSA instead lets a
*specific Kubernetes pod* assume a *specific, narrowly-scoped IAM role*. Least privilege, per
workload. This is how the platform add-ons get exactly the AWS permissions they need and nothing
more.

---

## Layer 3 — Data: `modules/rds`

A managed **PostgreSQL** database via RDS:

- Lives in **private subnets** — unreachable from the internet.
- **Encrypted at rest**, with automated backups.
- Credentials generated and stored in **AWS Secrets Manager**, never hard-coded.
- A **security group** that only allows connections from the EKS nodes.

This shows the pattern for any stateful dependency: private, encrypted, secrets-managed.

---

## Layer 4 — Platform services: `modules/platform-addons`

These are the cluster add-ons that make Kubernetes actually usable, installed via **Helm** (the
Kubernetes package manager) — all from Terraform:

- **Argo CD** — GitOps. Once installed, your *applications* deploy themselves by syncing from
  Git. Terraform builds the platform; Argo CD deploys the apps onto it. Clean separation.
- **AWS Load Balancer Controller** — turns Kubernetes Ingress resources into real AWS load balancers.
- **External DNS** — automatically manages Route 53 DNS records for your services.
- **Metrics Server** — powers autoscaling and `kubectl top`.

> 💡 **Teaching moment:** notice Terraform uses *three* providers here — `aws`, `kubernetes`,
> and `helm` — in one workflow. This is Terraform's superpower: one tool, one language, across
> every layer of the stack.

---

## How the environments compose it

Each directory in [`environments/`](../environments) is a thin *root module* that calls the
building blocks with environment-specific inputs:

```hcl
module "vpc" { source = "../../modules/vpc"; cidr = "10.0.0.0/16"; ... }
module "eks" { source = "../../modules/eks"; subnet_ids = module.vpc.private_subnet_ids; ... }
module "rds" { source = "../../modules/rds"; subnet_ids = module.vpc.private_subnet_ids; ... }
```

`dev` might run small, single-AZ, cheap. `prod` runs multi-AZ, larger instances, deletion
protection on. **Same modules, different inputs.** That's the whole game.

---

## <a name="-cost"></a>💰 Cost

This is **real, billable infrastructure**. Rough estimate if left running 24/7 in `dev`:

| Resource | Approx. cost |
|---|---|
| EKS control plane | ~$0.10/hour (~$73/mo) |
| 2× t3.medium nodes | ~$0.08/hour |
| NAT Gateway(s) | ~$0.045/hour + data |
| RDS db.t3.micro | ~$0.017/hour |
| **Total** | **~$5–8 / day** |

> ⚠️ **Always `terraform destroy` when you're done experimenting.** The single biggest
> beginner mistake is leaving an EKS cluster + NAT gateways running over a weekend. Set a billing
> alarm. The `dev` environment is tuned to be as cheap as possible (single NAT, small nodes).

---

## ✅ Key takeaways

- The platform is built in **dependency layers**: foundation → network → compute → data → services.
- Terraform infers ordering from references; you don't script it.
- **IRSA** gives least-privilege AWS access per pod; **private subnets + Secrets Manager** secure data.
- One Terraform workflow spans **AWS, Kubernetes, and Helm** providers.
- Environments are thin compositions of shared modules — consistency by construction.

➡️ **Next:** [`04-learning-path.md`](04-learning-path.md) — a file-by-file reading order to truly understand the code.
