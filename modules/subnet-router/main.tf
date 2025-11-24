module "subnet_router" {
  source = "../base-instance"

  name               = "subnet-router"
  subnet_id          = var.subnet_id
  vpc_id             = var.vpc_id
  vpc_cidr           = var.vpc_cidr
  tailscale_auth_key = var.tailscale_auth_key
  tailscale_args     = "--hostname=aws-subnet-router --advertise-routes=${var.advertised_routes} --advertise-tags=tag:subnet-router,tag:demo"
  instance_type      = var.instance_type
  use_spot_instance  = var.use_spot_instance
  spot_max_price     = var.spot_max_price

  tags = merge(var.tags, {
    Role = "subnet-router"
  })
}
