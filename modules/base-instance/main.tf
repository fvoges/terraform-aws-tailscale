# Data source for Ubuntu 22.04 ARM64 AMI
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

# IAM role for EC2 instance
resource "aws_iam_role" "this" {
  name_prefix = "tailscale-${var.name}-"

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

# Attach SSM managed policy for emergency access
resource "aws_iam_role_policy_attachment" "ssm" {
  role       = aws_iam_role.this.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# Attach CloudWatch agent policy for logging
resource "aws_iam_role_policy_attachment" "cloudwatch" {
  role       = aws_iam_role.this.name
  policy_arn = "arn:aws:iam::aws:policy/CloudWatchAgentServerPolicy"
}

# IAM instance profile
resource "aws_iam_instance_profile" "this" {
  name_prefix = "tailscale-${var.name}-"
  role        = aws_iam_role.this.name

  tags = var.tags
}

# Security group for Tailscale instance
resource "aws_security_group" "this" {
  name_prefix = "tailscale-${var.name}-"
  description = "Security group for Tailscale ${var.name}"
  vpc_id      = var.vpc_id

  # Ingress: Tailscale WireGuard
  ingress {
    description = "Tailscale WireGuard"
    from_port   = 41641
    to_port     = 41641
    protocol    = "udp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Egress: STUN Protocol for NAT traversal
  egress {
    description = "STUN Protocol for NAT traversal"
    from_port   = 3478
    to_port     = 3478
    protocol    = "udp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Egress: HTTPS for Tailscale control plane
  egress {
    description = "HTTPS for Tailscale control plane and DERP relays"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Egress: HTTP for apt package downloads and captive portal detection
  egress {
    description = "HTTP for apt packages and captive portal detection"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Egress: Tailscale WireGuard
  egress {
    description = "Tailscale WireGuard egress"
    from_port   = 41641
    to_port     = 41641
    protocol    = "udp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Egress: VPC internal traffic (for subnet router functionality)
  dynamic "egress" {
    for_each = var.vpc_cidr != null ? [1] : []
    content {
      description = "VPC internal traffic for subnet routing"
      from_port   = 0
      to_port     = 0
      protocol    = "-1"
      cidr_blocks = [var.vpc_cidr]
    }
  }

  tags = merge(var.tags, {
    Name = "tailscale-${var.name}"
  })
}

# CloudWatch log group for Tailscale daemon logs
resource "aws_cloudwatch_log_group" "daemon" {
  name              = "/tailscale/${var.name}/daemon"
  retention_in_days = 7
  tags              = var.tags
}

# CloudWatch log group for cloud-init logs
resource "aws_cloudwatch_log_group" "cloud_init" {
  name              = "/tailscale/${var.name}/cloud-init"
  retention_in_days = 7
  tags              = var.tags
}

# User data for cloud-init using templatefile function
locals {
  user_data = templatefile("${path.module}/templates/user-data.tpl.sh", {
    name               = var.name
    tailscale_auth_key = var.tailscale_auth_key
    tailscale_args     = var.tailscale_args
  })
}

# On-demand EC2 instance (conditional)
resource "aws_instance" "this" {
  count = var.use_spot_instance ? 0 : 1

  ami           = data.aws_ami.ubuntu_arm64.id
  instance_type = var.instance_type
  subnet_id     = var.subnet_id

  vpc_security_group_ids = [aws_security_group.this.id]
  iam_instance_profile   = aws_iam_instance_profile.this.name

  user_data = local.user_data

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required" # IMDSv2 only
    http_put_response_hop_limit = 1
    instance_metadata_tags      = "enabled"
  }

  tags = merge(var.tags, {
    Name = "tailscale-${var.name}"
  })
}

# Spot instance request (conditional)
# Using one-time/terminate to prevent zombie instances with expired auth keys.
# Persistent/stop behavior creates instances that cannot rejoin the Tailnet
# after interruption because ephemeral auth keys have expired.
resource "aws_spot_instance_request" "this" {
  count = var.use_spot_instance ? 1 : 0

  ami           = data.aws_ami.ubuntu_arm64.id
  instance_type = var.instance_type
  subnet_id     = var.subnet_id
  spot_price    = var.spot_max_price != "" ? var.spot_max_price : null

  vpc_security_group_ids         = [aws_security_group.this.id]
  iam_instance_profile           = aws_iam_instance_profile.this.name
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
    Name = "tailscale-${var.name}"
  })
}

# Propagate tags to the actual EC2 instance created by spot request
# aws_spot_instance_request.tags only tags the request, not the instance
resource "aws_ec2_tag" "spot_instance_tags" {
  for_each = var.use_spot_instance ? merge(var.tags, { Name = "tailscale-${var.name}" }) : {}

  resource_id = aws_spot_instance_request.this[0].spot_instance_id
  key         = each.key
  value       = each.value
}
