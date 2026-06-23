###############################################################################
# RDS MODULE — a managed PostgreSQL database, done securely.
#
# Demonstrates the standard pattern for any stateful dependency:
#   - lives in PRIVATE subnets (never reachable from the internet)
#   - ENCRYPTED at rest
#   - credentials GENERATED and stored in Secrets Manager (never hard-coded)
#   - a security group that only allows the app (EKS nodes) to connect
###############################################################################

terraform {
  required_version = ">= 1.5"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.0"
    }
  }
}

locals {
  tags = merge(var.tags, { Module = "rds", Database = var.identifier })
}

# -----------------------------------------------------------------------------
# Generate a strong master password. Storing it only in state/Secrets Manager,
# never in code. `random_password` keeps it out of plan output where possible.
# -----------------------------------------------------------------------------
resource "random_password" "master" {
  length  = 24
  special = true
  # RDS disallows a few characters in passwords.
  override_special = "!#$%&*()-_=+[]{}<>:?"
}

# -----------------------------------------------------------------------------
# DB subnet group — tells RDS which (private) subnets it may use.
# -----------------------------------------------------------------------------
resource "aws_db_subnet_group" "this" {
  name       = "${var.identifier}-subnets"
  subnet_ids = var.subnet_ids
  tags       = local.tags
}

# -----------------------------------------------------------------------------
# Security group: deny everything except PostgreSQL (5432) from allowed SGs.
# -----------------------------------------------------------------------------
resource "aws_security_group" "this" {
  name        = "${var.identifier}-rds"
  description = "Controls access to the ${var.identifier} database."
  vpc_id      = var.vpc_id
  tags        = local.tags
}

resource "aws_security_group_rule" "ingress" {
  for_each = toset(var.allowed_security_group_ids)

  type                     = "ingress"
  from_port                = 5432
  to_port                  = 5432
  protocol                 = "tcp"
  security_group_id        = aws_security_group.this.id
  source_security_group_id = each.value
  description              = "PostgreSQL from allowed workloads"
}

# -----------------------------------------------------------------------------
# The database instance itself.
# -----------------------------------------------------------------------------
resource "aws_db_instance" "this" {
  identifier     = var.identifier
  engine         = "postgres"
  engine_version = var.engine_version
  instance_class = var.instance_class

  allocated_storage = var.allocated_storage
  storage_type      = "gp3"
  storage_encrypted = true # encryption at rest, always

  db_name  = var.database_name
  username = var.username
  password = random_password.master.result

  db_subnet_group_name   = aws_db_subnet_group.this.name
  vpc_security_group_ids = [aws_security_group.this.id]
  multi_az               = var.multi_az
  publicly_accessible    = false # never expose a database to the internet

  backup_retention_period   = var.backup_retention_days
  deletion_protection       = var.deletion_protection
  skip_final_snapshot       = !var.deletion_protection
  final_snapshot_identifier = var.deletion_protection ? "${var.identifier}-final" : null

  # Surface logs and enable automatic minor version upgrades.
  auto_minor_version_upgrade = true
  apply_immediately          = false

  tags = local.tags
}

# -----------------------------------------------------------------------------
# Store the full connection details in Secrets Manager. Applications (or
# External Secrets) read them at runtime — they never live in app config.
# -----------------------------------------------------------------------------
resource "aws_secretsmanager_secret" "db" {
  name        = "${var.identifier}/credentials"
  description = "Connection credentials for the ${var.identifier} database."
  tags        = local.tags
}

resource "aws_secretsmanager_secret_version" "db" {
  secret_id = aws_secretsmanager_secret.db.id
  secret_string = jsonencode({
    username = var.username
    password = random_password.master.result
    engine   = "postgres"
    host     = aws_db_instance.this.address
    port     = aws_db_instance.this.port
    dbname   = var.database_name
  })
}
