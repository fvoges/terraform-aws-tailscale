output "instance_data" {
  description = "EC2 instance data of the subnet router"
  value       = module.subnet_router.instance
}

output "security_group_data" {
  description = "Security group data attached to the SSH server"
  value       = module.subnet_router.security_group
}

output "iam_instance_profile_data" {
  description = "IAM instance profile data for the SSH server"
  value       = module.subnet_router.iam_instance_profile
}

output "iam_role_data" {
  description = "IAM role data for the SSH server"
  value       = module.subnet_router.iam_role
}
