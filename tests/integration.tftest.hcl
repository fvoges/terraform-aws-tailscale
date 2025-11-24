# Terraform Test File for Tailscale AWS Infrastructure
#
# This test file validates the infrastructure deployment using Terraform's
# built-in test framework. Tests are organized into plan-time validations
# and apply-time verifications.

# Test configuration variables
# Note: Set TF_VAR_tailscale_tailnet environment variable before running tests
# Example: export TF_VAR_tailscale_tailnet="your-tailnet.ts.net"
# tailscale_tailnet is inherited from environment variable
variables {
  aws_region         = "us-west-2"
  instance_type      = "t4g.nano"
  use_spot_instances = false # Use on-demand for testing reliability
}

# Validate subnet router resources are configured correctly
run "validate_subnet_router_resources" {
  command = plan

  assert {
    condition     = module.subnet_router.instance_id != null
    error_message = "Subnet router instance must be created"
  }

  assert {
    condition     = length(regexall("tag:subnet-router", tailscale_tailnet_key.subnet_router.tags)) > 0
    error_message = "Subnet router auth key must have tag:subnet-router"
  }

  assert {
    condition     = tailscale_tailnet_key.subnet_router.ephemeral == true
    error_message = "Subnet router auth key must be ephemeral"
  }
}

# Validate SSH server resources are configured correctly
run "validate_ssh_server_resources" {
  command = plan

  assert {
    condition     = module.ssh_server.instance_id != null
    error_message = "SSH server instance must be created"
  }

  assert {
    condition     = length(regexall("tag:ssh-server", tailscale_tailnet_key.ssh_server.tags)) > 0
    error_message = "SSH server auth key must have tag:ssh-server"
  }

  assert {
    condition     = tailscale_tailnet_key.ssh_server.ephemeral == true
    error_message = "SSH server auth key must be ephemeral"
  }
}

# Validate security groups are created for both instances
run "validate_security_groups" {
  command = plan

  assert {
    condition     = module.subnet_router.security_group_id != null
    error_message = "Subnet router security group must exist"
  }

  assert {
    condition     = module.ssh_server.security_group_id != null
    error_message = "SSH server security group must exist"
  }
}

# Validate IAM roles are created for both instances
run "validate_iam_roles" {
  command = plan

  assert {
    condition     = module.subnet_router.iam_role_arn != null
    error_message = "Subnet router IAM role must exist"
  }

  assert {
    condition     = module.ssh_server.iam_role_arn != null
    error_message = "SSH server IAM role must exist"
  }
}

# Full deployment test with actual apply
# This test creates real resources and verifies they are properly configured
run "full_deployment_test" {
  command = apply

  assert {
    condition     = output.subnet_router_private_ip != null
    error_message = "Subnet router must have private IP assigned"
  }

  assert {
    condition     = output.ssh_server_private_ip != null
    error_message = "SSH server must have private IP assigned"
  }

  assert {
    condition     = output.vpc_cidr != null && output.vpc_cidr != ""
    error_message = "VPC CIDR must be available"
  }
}
