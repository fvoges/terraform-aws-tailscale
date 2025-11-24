# Data sources for default VPC and subnets
data "aws_vpc" "default" {
  default = true
}

data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }

  filter {
    name   = "default-for-az"
    values = ["true"]
  }
}

# Use first available subnet
locals {
  subnet_id = tolist(data.aws_subnets.default.ids)[0]
}

# Ephemeral auth key for subnet router
resource "tailscale_tailnet_key" "subnet_router" {
  reusable      = false
  ephemeral     = true
  preauthorized = true
  expiry        = 7200 # 2 hours - buffer for cloud-init delays
  description   = "Ephemeral key for subnet router"

  tags = [
    "tag:subnet-router",
    "tag:demo"
  ]
}

# Ephemeral auth key for SSH server
resource "tailscale_tailnet_key" "ssh_server" {
  reusable      = false
  ephemeral     = true
  preauthorized = true
  expiry        = 7200 # 2 hours - buffer for cloud-init delays
  description   = "Ephemeral key for SSH server"

  tags = [
    "tag:ssh-server",
    "tag:demo"
  ]
}

# Subnet router module instantiation
module "subnet_router" {
  source = "./modules/subnet-router"

  subnet_id          = local.subnet_id
  vpc_id             = data.aws_vpc.default.id
  vpc_cidr           = data.aws_vpc.default.cidr_block
  tailscale_auth_key = tailscale_tailnet_key.subnet_router.key
  advertised_routes  = data.aws_vpc.default.cidr_block
  instance_type      = var.instance_type
  use_spot_instance  = var.use_spot_instances
  spot_max_price     = var.spot_max_price

  tags = var.common_tags
}

# SSH server module instantiation
module "ssh_server" {
  source = "./modules/ssh-server"

  subnet_id          = local.subnet_id
  vpc_id             = data.aws_vpc.default.id
  tailscale_auth_key = tailscale_tailnet_key.ssh_server.key
  instance_type      = var.instance_type
  use_spot_instance  = var.use_spot_instances
  spot_max_price     = var.spot_max_price

  tags = var.common_tags
}

# Demo target module instantiation (optional - for subnet router demonstration)
# This instance has NO Tailscale and is only accessible via the subnet router
module "demo_target" {
  source = "./modules/demo-target"
  count  = var.deploy_demo_target ? 1 : 0

  name              = "demo-target"
  subnet_id         = local.subnet_id
  vpc_id            = data.aws_vpc.default.id
  vpc_cidr          = data.aws_vpc.default.cidr_block
  instance_type     = var.instance_type
  use_spot_instance = var.use_spot_instances
  spot_max_price    = var.spot_max_price
  enable_ssm        = true

  tags = merge(var.common_tags, {
    Purpose = "subnet-router-demo"
  })
}
