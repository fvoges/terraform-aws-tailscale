# Verification Commands
output "verification_commands" {
  description = "Commands to verify the deployment"
  value       = <<-EOT
# Check Tailscale status
tailscale status

# Test SSH access
ssh root@aws-ssh-server

# Test subnet router connectivity (access demo target web server)
curl ${module.demo_target.demo_url}

# Check CloudWatch logs
aws logs tail /tailscale/subnet-router/daemon --follow
aws logs tail /tailscale/ssh-server/daemon --follow

# Access instances via SSM (emergency)
aws ssm start-session --target ${module.subnet_router.instance_data.id}
aws ssm start-session --target ${module.ssh_server.instance_data.id}
aws ssm start-session --target ${module.demo_target.instance_id}
EOT
}
