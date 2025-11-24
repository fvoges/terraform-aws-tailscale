
# Demo Target Outputs (conditional)
output "demo_target_private_ip" {
  description = "Private IP of demo target - access via subnet router to test connectivity"
  value       = var.deploy_demo_target ? module.demo_target[0].private_ip : null
}

output "demo_target_demo_url" {
  description = "URL to access demo target via subnet router"
  value       = var.deploy_demo_target ? module.demo_target[0].demo_url : null
}

output "demo_target_instance_id" {
  description = "EC2 instance ID of the demo target"
  value       = var.deploy_demo_target ? module.demo_target[0].instance_id : null
}

# Verification Outputs
output "verification_commands" {
  description = "Commands to verify the deployment"
  value       = <<-EOT
    # Check Tailscale status
    tailscale status

    # Test SSH access
    ssh root@aws-ssh-server

    # Check CloudWatch logs
    aws logs tail /tailscale/subnet-router/daemon --follow
    aws logs tail /tailscale/ssh-server/daemon --follow

    # Access via SSM (emergency)
    aws ssm start-session --target ${module.subnet_router.instance_data.id}
    aws ssm start-session --target ${module.ssh_server.instance_data.id}
  EOT
}
