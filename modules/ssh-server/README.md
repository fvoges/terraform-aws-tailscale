# SSH Server Module

Specialized module for deploying a Tailscale SSH-enabled server on AWS. Demonstrates Tailscale SSH capabilities without traditional SSH key management.

## Features

- Tailscale SSH enabled
- No traditional SSH exposure to internet
- Tagged with `tag:ssh-server` and `tag:demo`

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
|------|---------|
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.6 |

## Providers

No providers.

## Modules

| Name | Source | Version |
|------|--------|---------|
| <a name="module_ssh_server"></a> [ssh\_server](#module\_ssh\_server) | ../base-instance | n/a |

## Resources

No resources.

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_instance_type"></a> [instance\_type](#input\_instance\_type) | EC2 instance type | `string` | `"t4g.nano"` | no |
| <a name="input_spot_max_price"></a> [spot\_max\_price](#input\_spot\_max\_price) | Maximum spot price (empty for on-demand price) | `string` | `""` | no |
| <a name="input_subnet_id"></a> [subnet\_id](#input\_subnet\_id) | Subnet ID for instance placement | `string` | n/a | yes |
| <a name="input_tags"></a> [tags](#input\_tags) | Tags to apply to resources | `map(string)` | `{}` | no |
| <a name="input_tailscale_auth_key"></a> [tailscale\_auth\_key](#input\_tailscale\_auth\_key) | Tailscale ephemeral auth key for SSH server | `string` | n/a | yes |
| <a name="input_use_spot_instance"></a> [use\_spot\_instance](#input\_use\_spot\_instance) | Use spot instance for cost optimization | `bool` | `true` | no |
| <a name="input_vpc_id"></a> [vpc\_id](#input\_vpc\_id) | VPC ID for security group creation | `string` | n/a | yes |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_iam_instance_profile_data"></a> [iam\_instance\_profile\_data](#output\_iam\_instance\_profile\_data) | IAM instance profile data for the SSH server |
| <a name="output_iam_role_data"></a> [iam\_role\_data](#output\_iam\_role\_data) | IAM role data for the SSH server |
| <a name="output_instance_data"></a> [instance\_data](#output\_instance\_data) | EC2 instance data of SSH server |
| <a name="output_security_group_data"></a> [security\_group\_data](#output\_security\_group\_data) | Security group data attached to the SSH server |
<!-- END_TF_DOCS -->
<!-- BEGINNING OF PRE-COMMIT-TERRAFORM DOCS HOOK -->
README.md updated successfully
<!-- END OF PRE-COMMIT-TERRAFORM DOCS HOOK -->
