output "instance" {
  description = "EC2 instance data"
  value       = try(aws_instance.this[0], aws_spot_instance_request.this[0], null)
}
output "security_group" {
  description = "Security group data attached to the instance"
  value       = aws_security_group.this
}

output "iam_role" {
  description = "IAM role data for the instance"
  value       = aws_iam_role.this
}

output "iam_instance_profile" {
  description = "IAM instance profile data"
  value       = aws_iam_instance_profile.this
}
