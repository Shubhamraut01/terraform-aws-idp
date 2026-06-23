###############################################################################
# VPC MODULE — the network foundation.
#
# Builds a VPC with public and private subnets spread across Availability Zones,
# an internet gateway, NAT gateway(s), route tables, and optional flow logs.
#
# Layout per AZ:
#   - 1 public subnet  (for load balancers + NAT gateways; routes to internet)
#   - 1 private subnet (for workloads + databases; outbound-only via NAT)
###############################################################################

terraform {
  required_version = ">= 1.5"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

# Look up the AZs available in the current region, then take the first N.
data "aws_availability_zones" "available" {
  state = "available"
}

locals {
  azs = slice(data.aws_availability_zones.available.names, 0, var.availability_zone_count)

  # Carve the VPC CIDR into subnets. With a /16 VPC, newbits=8 → /24 subnets.
  # Public subnets get the first block of indices; private the next block.
  public_subnet_cidrs = [
    for i in range(var.availability_zone_count) : cidrsubnet(var.cidr_block, 8, i)
  ]
  private_subnet_cidrs = [
    for i in range(var.availability_zone_count) : cidrsubnet(var.cidr_block, 8, i + 100)
  ]

  # One NAT for the whole VPC (cheap) or one per AZ (resilient).
  nat_gateway_count = var.single_nat_gateway ? 1 : var.availability_zone_count

  tags = merge(var.tags, { Module = "vpc", Network = var.name })
}

# -----------------------------------------------------------------------------
# The VPC itself.
# -----------------------------------------------------------------------------
resource "aws_vpc" "this" {
  cidr_block           = var.cidr_block
  enable_dns_support   = true # resources can resolve DNS
  enable_dns_hostnames = true # required for EKS, RDS endpoints, etc.

  tags = merge(local.tags, { Name = var.name })
}

# Internet gateway — the door to the public internet for public subnets.
resource "aws_internet_gateway" "this" {
  vpc_id = aws_vpc.this.id
  tags   = merge(local.tags, { Name = "${var.name}-igw" })
}

# -----------------------------------------------------------------------------
# Public subnets — one per AZ. Tagged for EKS to place public load balancers.
# -----------------------------------------------------------------------------
resource "aws_subnet" "public" {
  count = var.availability_zone_count

  vpc_id                  = aws_vpc.this.id
  cidr_block              = local.public_subnet_cidrs[count.index]
  availability_zone       = local.azs[count.index]
  map_public_ip_on_launch = true

  tags = merge(local.tags, {
    Name                     = "${var.name}-public-${local.azs[count.index]}"
    Tier                     = "public"
    "kubernetes.io/role/elb" = "1" # EKS: use these for internet-facing LBs
  })
}

# -----------------------------------------------------------------------------
# Private subnets — one per AZ. Workloads and databases live here.
# -----------------------------------------------------------------------------
resource "aws_subnet" "private" {
  count = var.availability_zone_count

  vpc_id            = aws_vpc.this.id
  cidr_block        = local.private_subnet_cidrs[count.index]
  availability_zone = local.azs[count.index]

  tags = merge(local.tags, {
    Name                              = "${var.name}-private-${local.azs[count.index]}"
    Tier                              = "private"
    "kubernetes.io/role/internal-elb" = "1" # EKS: use these for internal LBs
  })
}

# -----------------------------------------------------------------------------
# NAT gateways let private subnets reach the internet OUTBOUND only (pull images,
# call APIs) without being reachable INBOUND. Each needs a static public IP.
# -----------------------------------------------------------------------------
resource "aws_eip" "nat" {
  count  = local.nat_gateway_count
  domain = "vpc"
  tags   = merge(local.tags, { Name = "${var.name}-nat-${count.index}" })
}

resource "aws_nat_gateway" "this" {
  count = local.nat_gateway_count

  allocation_id = aws_eip.nat[count.index].id
  subnet_id     = aws_subnet.public[count.index].id # NAT lives in a public subnet
  tags          = merge(local.tags, { Name = "${var.name}-nat-${count.index}" })

  depends_on = [aws_internet_gateway.this]
}

# -----------------------------------------------------------------------------
# Routing. Public subnets route 0.0.0.0/0 to the internet gateway; private
# subnets route 0.0.0.0/0 to a NAT gateway.
# -----------------------------------------------------------------------------
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.this.id
  tags   = merge(local.tags, { Name = "${var.name}-public" })
}

resource "aws_route" "public_internet" {
  route_table_id         = aws_route_table.public.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.this.id
}

resource "aws_route_table_association" "public" {
  count          = var.availability_zone_count
  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}

# One private route table per AZ so each can use its own (or the shared) NAT.
resource "aws_route_table" "private" {
  count  = var.availability_zone_count
  vpc_id = aws_vpc.this.id
  tags   = merge(local.tags, { Name = "${var.name}-private-${local.azs[count.index]}" })
}

resource "aws_route" "private_nat" {
  count                  = var.availability_zone_count
  route_table_id         = aws_route_table.private[count.index].id
  destination_cidr_block = "0.0.0.0/0"
  # If single NAT, every private subnet points at the one NAT (index 0).
  nat_gateway_id = aws_nat_gateway.this[var.single_nat_gateway ? 0 : count.index].id
}

resource "aws_route_table_association" "private" {
  count          = var.availability_zone_count
  subnet_id      = aws_subnet.private[count.index].id
  route_table_id = aws_route_table.private[count.index].id
}

# -----------------------------------------------------------------------------
# VPC flow logs → CloudWatch. Records accepted/rejected traffic for auditing.
# -----------------------------------------------------------------------------
resource "aws_cloudwatch_log_group" "flow" {
  count             = var.enable_flow_logs ? 1 : 0
  name              = "/vpc/${var.name}/flow-logs"
  retention_in_days = 30
  tags              = local.tags
}

data "aws_iam_policy_document" "flow_assume" {
  count = var.enable_flow_logs ? 1 : 0
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["vpc-flow-logs.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "flow" {
  count              = var.enable_flow_logs ? 1 : 0
  name               = "${var.name}-vpc-flow-logs"
  assume_role_policy = data.aws_iam_policy_document.flow_assume[0].json
  tags               = local.tags
}

data "aws_iam_policy_document" "flow_permissions" {
  count = var.enable_flow_logs ? 1 : 0
  statement {
    actions = [
      "logs:CreateLogStream",
      "logs:PutLogEvents",
      "logs:DescribeLogGroups",
      "logs:DescribeLogStreams",
    ]
    resources = ["${aws_cloudwatch_log_group.flow[0].arn}:*"]
  }
}

resource "aws_iam_role_policy" "flow" {
  count  = var.enable_flow_logs ? 1 : 0
  name   = "flow-logs"
  role   = aws_iam_role.flow[0].id
  policy = data.aws_iam_policy_document.flow_permissions[0].json
}

resource "aws_flow_log" "this" {
  count                    = var.enable_flow_logs ? 1 : 0
  vpc_id                   = aws_vpc.this.id
  traffic_type             = "ALL"
  log_destination          = aws_cloudwatch_log_group.flow[0].arn
  iam_role_arn             = aws_iam_role.flow[0].arn
  max_aggregation_interval = 600
  tags                     = local.tags
}
