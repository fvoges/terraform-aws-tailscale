module "ssh_server" {
  source = "../base-instance"

  name               = "ssh-server"
  subnet_id          = var.subnet_id
  vpc_id             = var.vpc_id
  tailscale_auth_key = var.tailscale_auth_key
  tailscale_args     = "--hostname=aws-ssh-server --ssh --advertise-tags=tag:ssh-server,tag:demo"
  instance_type      = var.instance_type
  use_spot_instance  = var.use_spot_instance
  spot_max_price     = var.spot_max_price

  tags = merge(var.tags, {
    Role = "ssh-server"
  })
}
