output "instance_id" {
  description = "EC2 instance ID of the demo target"
  value       = try(aws_instance.this[0].id, aws_spot_instance_request.this[0].spot_instance_id, null)
}

output "private_ip" {
  description = "Private IP address - use this to test connectivity via subnet router"
  value       = try(aws_instance.this[0].private_ip, aws_spot_instance_request.this[0].private_ip, null)
}

output "demo_url" {
  description = "URL to access the demo target via subnet router"
  value       = "http://${try(aws_instance.this[0].private_ip, aws_spot_instance_request.this[0].private_ip, "PENDING")}"
}

output "security_group_id" {
  description = "Security group ID attached to the demo target"
  value       = aws_security_group.this.id
}

output "verification_commands" {
  description = "Commands to verify demo target connectivity via subnet router"
  value       = <<-EOT
    # From your Tailscale-connected device, test HTTP:
    curl http://${try(aws_instance.this[0].private_ip, aws_spot_instance_request.this[0].private_ip, "PENDING")}

    # Test ping via subnet router:
    ping ${try(aws_instance.this[0].private_ip, aws_spot_instance_request.this[0].private_ip, "PENDING")}

    # Emergency SSM access (if enabled):
    aws ssm start-session --target ${try(aws_instance.this[0].id, aws_spot_instance_request.this[0].spot_instance_id, "PENDING")}
  EOT
}
