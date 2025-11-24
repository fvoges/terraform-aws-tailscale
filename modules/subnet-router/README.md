# Subnet Router Module

Specialized module for deploying a Tailscale subnet router on AWS. Advertises VPC CIDR blocks to the Tailnet, enabling secure access to private AWS resources.

## Features

- Advertises VPC routes to Tailscale mesh
- IP forwarding enabled for routing functionality
- Tagged with `tag:subnet-router` and `tag:demo`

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
| <a name="module_subnet_router"></a> [subnet\_router](#module\_subnet\_router) | ../base-instance | n/a |

## Resources

No resources.

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_advertised_routes"></a> [advertised\_routes](#input\_advertised\_routes) | CIDR blocks to advertise (comma-separated) | `string` | n/a | yes |
| <a name="input_instance_type"></a> [instance\_type](#input\_instance\_type) | EC2 instance type | `string` | `"t4g.nano"` | no |
| <a name="input_spot_max_price"></a> [spot\_max\_price](#input\_spot\_max\_price) | Maximum spot price (empty for on-demand price) | `string` | `""` | no |
| <a name="input_subnet_id"></a> [subnet\_id](#input\_subnet\_id) | Subnet ID for instance placement | `string` | n/a | yes |
| <a name="input_tags"></a> [tags](#input\_tags) | Tags to apply to resources | `map(string)` | `{}` | no |
| <a name="input_tailscale_auth_key"></a> [tailscale\_auth\_key](#input\_tailscale\_auth\_key) | Tailscale ephemeral auth key for subnet router | `string` | n/a | yes |
| <a name="input_use_spot_instance"></a> [use\_spot\_instance](#input\_use\_spot\_instance) | Use spot instance for cost optimization | `bool` | `true` | no |
| <a name="input_vpc_cidr"></a> [vpc\_cidr](#input\_vpc\_cidr) | VPC CIDR block to advertise and route | `string` | n/a | yes |
| <a name="input_vpc_id"></a> [vpc\_id](#input\_vpc\_id) | VPC ID for security group creation | `string` | n/a | yes |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_iam_instance_profile_data"></a> [iam\_instance\_profile\_data](#output\_iam\_instance\_profile\_data) | IAM instance profile data for the SSH server |
| <a name="output_iam_role_data"></a> [iam\_role\_data](#output\_iam\_role\_data) | IAM role data for the SSH server |
| <a name="output_instance_data"></a> [instance\_data](#output\_instance\_data) | EC2 instance data of the subnet router |
| <a name="output_security_group_data"></a> [security\_group\_data](#output\_security\_group\_data) | Security group data attached to the SSH server |
<!-- END_TF_DOCS -->
<!-- BEGINNING OF PRE-COMMIT-TERRAFORM DOCS HOOK -->
README.md updated successfully
<!-- END OF PRE-COMMIT-TERRAFORM DOCS HOOK -->
