###############################################################################
# DEV ENVIRONMENT — the composition layer.
#
# Notice how little "real" infrastructure is declared here directly. This file
# mostly CALLS modules and WIRES their outputs into each other's inputs. That
# wiring (e.g. module.eks consuming module.vpc.private_subnet_ids) is how
# Terraform infers the dependency graph and build order automatically.
#
# Read this alongside docs/04-learning-path.md Stage 4.
###############################################################################

locals {
  name = "${var.project}-${var.environment}" # e.g. "idp-dev"
}

# =============================================================================
# Layer 1 — Network. (See modules/vpc)
# =============================================================================
module "vpc" {
  source = "../../modules/vpc"

  name                    = local.name
  cidr_block              = var.vpc_cidr
  availability_zone_count = var.availability_zone_count
  single_nat_gateway      = var.single_nat_gateway
}

# =============================================================================
# Layer 2 — Compute. The EKS cluster runs in the VPC's PRIVATE subnets.
# =============================================================================
module "eks" {
  source = "../../modules/eks"

  cluster_name       = local.name
  kubernetes_version = var.kubernetes_version
  subnet_ids         = module.vpc.private_subnet_ids # ← wired from the vpc module

  node_instance_types = var.node_instance_types
  node_desired_size   = var.node_desired_size
  node_min_size       = 1
  node_max_size       = var.node_max_size
}

# =============================================================================
# IRSA — a least-privilege IAM role for the AWS Load Balancer Controller pod.
# (See modules/irsa) The policy JSON is the standard controller permission set.
# =============================================================================
module "lb_controller_irsa" {
  source = "../../modules/irsa"

  role_name            = "${local.name}-aws-lb-controller"
  oidc_provider_arn    = module.eks.oidc_provider_arn
  oidc_provider_url    = module.eks.oidc_provider_url
  namespace            = "kube-system"
  service_account_name = "aws-load-balancer-controller"
  inline_policy_json   = file("${path.module}/policies/aws-lb-controller.json")
}

# =============================================================================
# Layer 4 — Platform services installed via Helm. (See modules/platform-addons)
# Depends implicitly on the cluster (via cluster_name) and on the IRSA role.
# =============================================================================
module "platform_addons" {
  source = "../../modules/platform-addons"

  cluster_name = module.eks.cluster_name
  vpc_id       = module.vpc.vpc_id
  region       = var.region

  enable_argocd                         = true
  enable_metrics_server                 = true
  enable_aws_load_balancer_controller   = true
  aws_load_balancer_controller_role_arn = module.lb_controller_irsa.role_arn
}

# =============================================================================
# Layer 3 — Data. PostgreSQL in private subnets; only EKS nodes may connect.
# (See modules/rds)
# =============================================================================
module "rds" {
  source = "../../modules/rds"

  identifier                 = local.name
  vpc_id                     = module.vpc.vpc_id
  subnet_ids                 = module.vpc.private_subnet_ids
  allowed_security_group_ids = [module.eks.cluster_security_group_id]

  instance_class      = var.db_instance_class
  multi_az            = var.db_multi_az
  deletion_protection = var.db_deletion_protection
}
