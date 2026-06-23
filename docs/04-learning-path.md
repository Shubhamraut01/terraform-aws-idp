# 04 · Guided tour (file-by-file)

> **Goal:** don't just copy this repo — *understand* it. This is a suggested reading order that
> takes you from "never written Terraform" to "I get how a real platform fits together."

Take it in stages. Each stage has a goal, the files to read, and a thing to *do*.

---

## Stage 1 — Your very first apply (15 min)

**Goal:** experience the `init → plan → apply → destroy` loop on something safe and nearly free.

📁 [`examples/00-hello-terraform/`](../examples/00-hello-terraform)

1. Read [`main.tf`](../examples/00-hello-terraform/main.tf) top to bottom — it's heavily commented.
2. Run it:
   ```bash
   cd examples/00-hello-terraform
   terraform init      # watch it download the AWS provider
   terraform plan      # read the "+ create" output — nothing has happened yet
   terraform apply     # type "yes" — now the bucket exists
   terraform destroy   # clean up
   ```
3. **Do:** change the `project_name` variable, run `plan` again, and watch Terraform compute a diff.

**You now understand:** providers, resources, variables, outputs, and the plan/apply cycle.

---

## Stage 2 — Understand state and the backend (20 min)

**Goal:** understand the most important concept — state — and how teams share it.

📁 [`bootstrap/`](../bootstrap)

1. Re-read the **State** section of [`02-terraform-concepts.md`](02-terraform-concepts.md#-state--the-most-important-concept).
2. Read [`bootstrap/main.tf`](../bootstrap/main.tf). Notice it creates the S3 bucket + DynamoDB
   table that *every other config* will use to store state.
3. Note the chicken-and-egg comment: bootstrap uses *local* state because the remote backend
   doesn't exist yet.

**You now understand:** why state exists, remote backends, locking, and why even the backend is
managed as code.

---

## Stage 3 — Read a real module (30 min)

**Goal:** understand how a reusable building block is structured.

📁 [`modules/vpc/`](../modules/vpc)

Every module in this repo follows the same convention — read them in this order:

1. [`README.md`](../modules/vpc/README.md) — what it does and how to use it.
2. [`variables.tf`](../modules/vpc/variables.tf) — the **inputs** (the module's "API").
3. [`main.tf`](../modules/vpc/main.tf) — the **logic** (what it creates).
4. [`outputs.tf`](../modules/vpc/outputs.tf) — the **outputs** (what it hands back to callers).

This `variables → main → outputs` structure is the standard. Once you've read one module this
way, every other module (`eks`, `rds`, `irsa`, `platform-addons`) will feel familiar.

**You now understand:** module structure, inputs/outputs as a contract, and how to read any
Terraform module — including ones from the public registry.

---

## Stage 4 — See how environments compose modules (20 min)

**Goal:** understand the `modules` vs `environments` split — the pattern that makes IaC scale.

📁 [`environments/dev/`](../environments/dev)

1. Read [`main.tf`](../environments/dev/main.tf). Notice it contains *almost no resources* — it
   just calls modules and wires their outputs into each other's inputs
   (`module.eks` consumes `module.vpc.private_subnet_ids`).
2. Read [`backend.tf`](../environments/dev/backend.tf) — this is where it plugs into the S3 state
   created in Stage 2.
3. Compare `environments/dev` with `environments/prod`. Same modules — the differences are all in
   *values* (instance sizes, AZ counts, deletion protection).

**You now understand:** composition, dependency wiring between modules, and how one codebase
serves many environments without duplication.

---

## Stage 5 — Deploy the real thing (optional, costs money)

**Goal:** stand up the actual platform end-to-end.

> ⚠️ Real, billable resources. Read [`03-architecture.md` § Cost](03-architecture.md#-cost) first.
> **Destroy it when you're done.**

```bash
cd bootstrap && terraform init && terraform apply         # one time
cd ../environments/dev && terraform init && terraform apply
# ... explore with kubectl ...
terraform destroy                                          # don't skip this
```

Then read [`runbook.md`](runbook.md) for day-2 operations.

---

## Stage 6 — Make it yours

The best way to learn is to break and extend things:

- Add an output to a module and surface it up to the environment.
- Add a second node group to the EKS module, sized differently.
- Add a new platform add-on (e.g. `cert-manager`) to `platform-addons`.
- Write a `staging` tfvars that sits between `dev` and `prod`.
- Wire up the CI workflow ([`.github/workflows/ci.yml`](../.github/workflows/ci.yml)) on your fork
  and watch a plan post itself to a PR.

---

## ✅ You've got it

If you've worked through Stages 1–4, you understand Terraform better than most people who list it
on their résumé. Stages 5–6 turn that understanding into operational experience.

Now go build something — and tell people what you learned. 🚀
