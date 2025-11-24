# Demo Target Module
# Deploys an EC2 instance WITHOUT Tailscale to demonstrate subnet router connectivity.
# This instance is only accessible from within the VPC, proving traffic flows through
# the subnet router when accessed from Tailscale-connected devices.

# -----------------------------------------------------------------------------
# Data Sources
# -----------------------------------------------------------------------------

# Ubuntu 22.04 ARM64 AMI (same as other modules for consistency)
data "aws_ami" "ubuntu_arm64" {
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-arm64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }

  filter {
    name   = "architecture"
    values = ["arm64"]
  }
}

# -----------------------------------------------------------------------------
# IAM Resources (conditional - only if SSM is enabled)
# -----------------------------------------------------------------------------

resource "aws_iam_role" "this" {
  count       = var.enable_ssm ? 1 : 0
  name_prefix = "demo-target-"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      }
    ]
  })

  tags = var.tags
}

resource "aws_iam_role_policy_attachment" "ssm" {
  count      = var.enable_ssm ? 1 : 0
  role       = aws_iam_role.this[0].name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "this" {
  count       = var.enable_ssm ? 1 : 0
  name_prefix = "demo-target-"
  role        = aws_iam_role.this[0].name

  tags = var.tags
}

# -----------------------------------------------------------------------------
# Security Group - VPC Internal Access Only
# -----------------------------------------------------------------------------

resource "aws_security_group" "this" {
  name_prefix = "demo-target-"
  description = "Demo target - VPC internal access only (no internet ingress)"
  vpc_id      = var.vpc_id

  # Ingress: HTTP from VPC CIDR only (for demo verification via subnet router)
  ingress {
    description = "HTTP from VPC CIDR only (subnet router access)"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = [var.vpc_cidr]
  }

  # Ingress: ICMP ping from VPC CIDR only (for connectivity testing)
  ingress {
    description = "ICMP ping from VPC CIDR only"
    from_port   = -1
    to_port     = -1
    protocol    = "icmp"
    cidr_blocks = [var.vpc_cidr]
  }

  # Egress: HTTPS for SSM and package updates
  egress {
    description = "HTTPS for SSM and package updates"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Egress: HTTP for apt package downloads
  egress {
    description = "HTTP for apt packages"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(var.tags, {
    Name = "demo-target-sg"
  })
}

# -----------------------------------------------------------------------------
# User Data
# -----------------------------------------------------------------------------

locals {
  user_data = templatefile("${path.module}/templates/user-data.tpl.sh", {
    name = var.name
  })
}

# -----------------------------------------------------------------------------
# EC2 Instance (On-Demand)
# -----------------------------------------------------------------------------

resource "aws_instance" "this" {
  count = var.use_spot_instance ? 0 : 1

  ami           = data.aws_ami.ubuntu_arm64.id
  instance_type = var.instance_type
  subnet_id     = var.subnet_id

  vpc_security_group_ids = [aws_security_group.this.id]
  iam_instance_profile   = var.enable_ssm ? aws_iam_instance_profile.this[0].name : null

  user_data = local.user_data

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required" # IMDSv2 only
    http_put_response_hop_limit = 1
    instance_metadata_tags      = "enabled"
  }

  tags = merge(var.tags, {
    Name = "demo-target"
    Role = "demo-target"
  })
}

# -----------------------------------------------------------------------------
# EC2 Spot Instance
# -----------------------------------------------------------------------------

resource "aws_spot_instance_request" "this" {
  count = var.use_spot_instance ? 1 : 0

  ami           = data.aws_ami.ubuntu_arm64.id
  instance_type = var.instance_type
  subnet_id     = var.subnet_id
  spot_price    = var.spot_max_price != "" ? var.spot_max_price : null

  vpc_security_group_ids         = [aws_security_group.this.id]
  iam_instance_profile           = var.enable_ssm ? aws_iam_instance_profile.this[0].name : null
  wait_for_fulfillment           = true
  spot_type                      = "one-time"
  instance_interruption_behavior = "terminate"

  user_data = local.user_data

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
    instance_metadata_tags      = "enabled"
  }

  tags = merge(var.tags, {
    Name = "demo-target"
    Role = "demo-target"
  })
}

# Propagate tags to spot instance (spot requests don't auto-tag the instance)
resource "aws_ec2_tag" "spot_instance_tags" {
  for_each = var.use_spot_instance ? merge(var.tags, {
    Name = "demo-target"
    Role = "demo-target"
  }) : {}

  resource_id = aws_spot_instance_request.this[0].spot_instance_id
  key         = each.key
  value       = each.value
}
