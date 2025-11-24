# Demo Target Module

This module deploys a simple EC2 instance that serves as a **demonstration target** for the Tailscale subnet router. It is intentionally NOT part of the Tailnet, proving that the subnet router enables access to private VPC resources.

## Purpose

The demo target proves that the subnet router works by:

1. **No Tailscale Agent**: This instance has no Tailscale installed
2. **No Public HTTP Access**: Security group only allows HTTP from within the VPC CIDR
3. **VPC-Internal Only**: The only way to reach this instance is through the subnet router's advertised routes

## Traffic Flow

```mermaid
graph LR

TS["Tailscale CLient"]
SNR["Sub-net Router<br>(Tailscale node)"]
DT["Demo Target"]


TS -->|Connect to VPC IP<br> via Mesh VPN| SNR
SNR -->|VPC Traffic| DT

```

## Testing Connectivity

After deployment, from a Tailscale-connected device:

```bash
# Get the private IP from Terraform output
DEMO_IP=$(terraform output -raw demo_target_private_ip)

# Test HTTP via subnet router
curl http://$DEMO_IP

# Test ping via subnet router
ping $DEMO_IP

# This should NOT work (no public access):
# curl http://<public-ip>:80  # Will timeout
```

## Security Notes

- **No SSH access**: Use SSM Session Manager if needed
- **No public HTTP**: Only accessible via VPC internal traffic
- **IMDSv2 required**: Protects against SSRF attacks
- **Minimal IAM**: Only SSM permissions if enabled

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
|------|---------|
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.6 |
| <a name="requirement_aws"></a> [aws](#requirement\_aws) | ~> 5.0 |

## Providers

| Name | Version |
|------|---------|
| <a name="provider_aws"></a> [aws](#provider\_aws) | 5.100.0 |

## Modules

No modules.

## Resources

| Name | Type |
|------|------|
| [aws_ec2_tag.spot_instance_tags](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/ec2_tag) | resource |
| [aws_iam_instance_profile.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_instance_profile) | resource |
| [aws_iam_role.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role) | resource |
| [aws_iam_role_policy_attachment.ssm](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy_attachment) | resource |
| [aws_instance.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/instance) | resource |
| [aws_security_group.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/security_group) | resource |
| [aws_spot_instance_request.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/spot_instance_request) | resource |
| [aws_ami.ubuntu_arm64](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/ami) | data source |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_enable_ssm"></a> [enable\_ssm](#input\_enable\_ssm) | Enable SSM for emergency access | `bool` | `true` | no |
| <a name="input_instance_type"></a> [instance\_type](#input\_instance\_type) | EC2 instance type (ARM-based recommended for cost optimization) | `string` | `"t4g.nano"` | no |
| <a name="input_name"></a> [name](#input\_name) | Name identifier for the demo target instance | `string` | `"demo-target"` | no |
| <a name="input_spot_max_price"></a> [spot\_max\_price](#input\_spot\_max\_price) | Maximum spot price (empty for on-demand price) | `string` | `""` | no |
| <a name="input_subnet_id"></a> [subnet\_id](#input\_subnet\_id) | Subnet ID for instance placement | `string` | n/a | yes |
| <a name="input_tags"></a> [tags](#input\_tags) | Tags to apply to resources | `map(string)` | `{}` | no |
| <a name="input_use_spot_instance"></a> [use\_spot\_instance](#input\_use\_spot\_instance) | Use spot instance for cost optimization | `bool` | `true` | no |
| <a name="input_vpc_cidr"></a> [vpc\_cidr](#input\_vpc\_cidr) | VPC CIDR block - only traffic from this range can access the demo target | `string` | n/a | yes |
| <a name="input_vpc_id"></a> [vpc\_id](#input\_vpc\_id) | VPC ID for security group creation | `string` | n/a | yes |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_demo_url"></a> [demo\_url](#output\_demo\_url) | URL to access the demo target via subnet router |
| <a name="output_instance_id"></a> [instance\_id](#output\_instance\_id) | EC2 instance ID of the demo target |
| <a name="output_private_ip"></a> [private\_ip](#output\_private\_ip) | Private IP address - use this to test connectivity via subnet router |
| <a name="output_security_group_id"></a> [security\_group\_id](#output\_security\_group\_id) | Security group ID attached to the demo target |
| <a name="output_verification_commands"></a> [verification\_commands](#output\_verification\_commands) | Commands to verify demo target connectivity via subnet router |
<!-- END_TF_DOCS -->
