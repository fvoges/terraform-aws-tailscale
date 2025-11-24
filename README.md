# Tailscale AWS Infrastructure

Terraform module for deploying infrastructure on AWS to demonstrate Tailscale functionality.

## Assumptions

For simplicity:

- AWS account with Admin access (I've used freshly a sandbox account created using AWS Organizations)
- Tailscale account with admin access (I've used a brand new Tailscale account)

## Notes

This is a simple demo and is taking an easy approach to

- I've used both, AWS SSO and simple API credentials to allow Terraform to authenticate to AWS
- I've used both API keys and OAuth to allow Terraform to authenticate to Tailscale
- I've used `direnv` and `.envrc` to set the appropriate environment variables, but it's not required
- The code supports passing a VPC, but I've only tested it using the default VPC
- The nodes are configure to logout of the tailnet on shutdown. This was done to simplify testing.

The code also configures SSM and CloudWatch. It's not part of the requirements, but it was useful during testing.

> **NOTE:**
>
> The code creates pre-approved keys to provision the nodes. But those keys are single use and have a short expiration. Since Terraform will save those in its state, this can cause problems if you re-provision one of the instances later.
>
> There are ways around this, but for this exercise, it wasn't worth the effort. For a production environment, I'd probably use Workload Identity Federation and move the authentication to the node itself using instance profiles.

### Direnv (optional)

To avoid having credentials exposed globally in my environment, I've used [direnv](https://direnv.net) to expose the necessary environment variables to Terraform:

```shell
# Get API key from: https://login.tailscale.com/admin/settings/keys
export TAILSCALE_API_KEY="tskey-api-xxxxx"

# AWS Configuration (optional - can use ~/.aws/credentials and ~/.aws/config instead)
export AWS_ACCESS_KEY_ID="your-access-key"
export AWS_SECRET_ACCESS_KEY="your-secret-key"
export AWS_REGION="eu_west-2"
```

If you're not using `direnv`, you can just set those environment variables manually before running Terraform. See the quick start section below.

## What is configured

- **Subnet Router**: EC2 instance with Tailscale client that exposes the VPC CIDR to the tailnet
- **SSH Server**: EC2 instance with Tailscale client and Tailscale SSH enabled
- **Demo Target**: EC2 instance that without Tailscale client and simple web page to demonstrate VPC connectivity over Tailnet

## Architecture

### Environment architecture

The code in this repo will setup three AWS EC2 instances in the AWS VPC, two connected to the Tailscale Tailnet, and one that it's not.

One of the Tailscale node will act as a sub-net router, allowing other nodes in the Tailnet to access the AWS VPC. In this example, the demo target is running a web server with a simple web page. The instance is not accessible from the internet (you can try connecting to its public IP), but it's accessible over the Tailnet using the sub-net router node.

The other instance is connected to the tailnet and has Tailnet SSH enabled.

This is the he high level overview of the architecture:

```mermaid
flowchart LR
    subgraph User[Remote User]
        Client[Tailnet]
    end

    subgraph AWS["AWS VPC"]
        SR[Subnet Router]
        SSH[SSH Server]
        DT[Demo Target]
    end

    Client -.->|Tailscale VPN| SR
    Client -.->|Tailscale VPN| SSH
    SR -->|VPC Routes| DT
```

### How Tailscale Works

Tailscale uses a centralized control plane for authentication, authorization, and key exchange, but data never flows through it.

When devices join a Tailnet, they authenticate with the control plane, and receive their configuration. Once authenticated, devices establish direct, peer-to-peer encrypted connections using WireGuard. This means that network traffic travels directly between devices without passing through Tailscale's servers.

The control plane handles authentication and key distribution. Data flows directly between clients using WireGuard encryption.

```mermaid
flowchart RL
    subgraph Control["Tailscale Control Plane"]
        Coord[Coordination Server]
    end

    subgraph Clients["Tailnet Devices"]
        direction TB
        A[Client A]
        B[Client B]
    end

    A <-.->|Direct WireGuard| B
    A -->|Key Exchange & Auth| Coord
    B -->|Key Exchange & Auth| Coord
```

## Prerequisites

- Terraform (I've used the current release: v1.14.0)
- AWS admin account with programmatic access (Keys or SSO login)
- Tailscale admin account with API key
- AWS CLI v2 (for testing and verification)

### Required Tailscale ACLs

The code assumes that you have a clean Tailnet setup with default ACLs

The code uses tags for the Tailscale nodes it manages. Since these are managed via de ACLs configuration in the Tailscale Admin Console, you will have to add them before running Terraform.

The expected tags are:

- `demo` - If using OAuth, this tags needs to be owned by `tag:provisioner`
- `ssh-server` - If using OAuth, this tags needs to be owned by `tag:provisioner`
- `subnet-router` - If using OAuth, this tags needs to be owned by `tag:provisioner`
- `provisioner` - Only required if using OAuth

#### Setting up the tags

To edit the tags, go to the  the [Visual ACLs Editor](https://login.tailscale.com/admin/acls/visual/tags) in the Admin UI, and add the tags one by one.

They should look like this when you're done:

![Tailscale ACLs visual editor showing the tags configured](images/acls.png)

You can also use the [JSON ACLs editor](https://login.tailscale.com/admin/acls/file) and paste the JSON below in an appropriate place in the existing JSON (there should a `tagOwners` section be commented out somewhere in the file):

```json
"tagOwners": {
  "tag:demo":          ["tag:provisioner"],
  "tag:ssh-server":    ["tag:provisioner"],
  "tag:subnet-router": ["tag:provisioner"],
  "tag:provisioner":   [],
},
```

Screenshot of the JSON editor showing the tags:

![Tailscale ACLs JSON editor showing the tags in the JSON file](images/json_editor.png)

If you're in doubt, the Visual Editor is probably easier.

## Quick start

These instructions assume that you're using API Keys to authenticate to Tailscale. Using OAuth is possible, but requires extra setup.

After running the code, you will have to accept the sub-net routing in the Tailscale Admin console following the instructions from the [official documentation](https://tailscale.com/kb/1019/subnets#enable-subnet-routes-from-the-admin-console). Optionally, you can setup auto-approve using ACLs (see "Tailscale ACL Configuration" below).

After creating the infrastructure with Terraform, You should see some instructions in the outputs. The instructions will show the names and the IP address of the instance that it's not in the Tailnet.

### Creating the infrastructure

```bash
# 1. Configure environment variables
# Get API key from: https://login.tailscale.com/admin/settings/keys
export TAILSCALE_API_KEY="tskey-api-xxxxx"

# AWS Configuration (optional - can use ~/.aws/credentials and ~/.aws/config instead)
export AWS_ACCESS_KEY_ID="your-access-key"
export AWS_SECRET_ACCESS_KEY="your-secret-key"
export AWS_REGION="eu_west-2"


# 2. Deploy infrastructure (no terraform.tfvars needed!)
terraform init
terraform plan
terraform apply

# 3. Verify deployment
tailscale status
ssh root@aws-ssh-server
curl http://<DEMO_TARGET_IP>
```

If successful, you should see a message like this:

```shell
Apply complete! Resources: 23 added, 0 changed, 0 destroyed.

Outputs:

verification_commands = <<EOT
# Check Tailscale status
tailscale status

# Test SSH access
ssh root@aws-ssh-server

# Test subnet router connectivity (access demo target web server)
curl http://172.31.19.198

# Check CloudWatch logs
aws logs tail /tailscale/subnet-router/daemon --follow
aws logs tail /tailscale/ssh-server/daemon --follow

# Access instances via SSM (emergency)
aws ssm start-session --target i-064e77145016cd0e9
aws ssm start-session --target i-0a2d5c6e9fba9d39b
aws ssm start-session --target i-0374c97a1cbd03b6f

EOT
```

## Tailscale ACL Configuration (optional)

To auto-approve the subnet routing, you will have to setup some simple ACLs in the Admin console.

Before deploying, configure your Tailscale ACLs to auto-approve subnet routes. This is required for the subnet router to advertise routes without manual approval.

For least-privilege security, configure `autoApprovers` for your specific VPC CIDR. The AWS default VPC typically uses `172.31.0.0/16`. You can verify with the AWS CLI tool:

```bash
aws ec2 describe-vpcs --filters "Name=is-default,Values=true" --query "Vpcs[0].CidrBlock" --output text
```

Add the following to your Tailscale ACL at <https://login.tailscale.com/admin/acls>:

```json
{
  "autoApprovers": {
    "routes": {
      "172.31.0.0/16": ["tag:subnet-router"]
    }
  }
}
```

Replace `172.31.0.0/16` with your actual VPC CIDR if different.

> **Important**:
>
> Auto-approval only triggers when routes are first advertised. Configure the ACL *before* running `terraform apply`. If you update the ACL after deployment, re-advertise routes via SSM:
>
> ```bash
> # Login to the sub-net-router node and run:
> sudo tailscale down && sudo tailscale up --advertise-routes=REPLACE_THIS_WTITH_YOUR_CIDR_BLOCK
> ```

## Module Documentation

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
|------|---------|
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.6 |
| <a name="requirement_aws"></a> [aws](#requirement\_aws) | ~> 5.0 |
| <a name="requirement_tailscale"></a> [tailscale](#requirement\_tailscale) | ~> 0.13 |

## Providers

| Name | Version |
|------|---------|
| <a name="provider_aws"></a> [aws](#provider\_aws) | 5.100.0 |
| <a name="provider_tailscale"></a> [tailscale](#provider\_tailscale) | 0.24.0 |

## Modules

| Name | Source | Version |
|------|--------|---------|
| <a name="module_demo_target"></a> [demo\_target](#module\_demo\_target) | ./modules/demo-target | n/a |
| <a name="module_ssh_server"></a> [ssh\_server](#module\_ssh\_server) | ./modules/ssh-server | n/a |
| <a name="module_subnet_router"></a> [subnet\_router](#module\_subnet\_router) | ./modules/subnet-router | n/a |

## Resources

| Name | Type |
|------|------|
| [tailscale_tailnet_key.ssh_server](https://registry.terraform.io/providers/tailscale/tailscale/latest/docs/resources/tailnet_key) | resource |
| [tailscale_tailnet_key.subnet_router](https://registry.terraform.io/providers/tailscale/tailscale/latest/docs/resources/tailnet_key) | resource |
| [aws_subnets.default](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/subnets) | data source |
| [aws_vpc.default](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/vpc) | data source |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_aws_access_key_id"></a> [aws\_access\_key\_id](#input\_aws\_access\_key\_id) | AWS access key ID (defaults to AWS\_ACCESS\_KEY\_ID env var or ~/.aws/credentials) | `string` | `null` | no |
| <a name="input_aws_profile"></a> [aws\_profile](#input\_aws\_profile) | AWS profile name (defaults to AWS\_PROFILE env var or 'default' profile) | `string` | `null` | no |
| <a name="input_aws_region"></a> [aws\_region](#input\_aws\_region) | AWS region for deployment (defaults to AWS\_REGION or AWS\_DEFAULT\_REGION env var, or ~/.aws/config) | `string` | `null` | no |
| <a name="input_aws_secret_access_key"></a> [aws\_secret\_access\_key](#input\_aws\_secret\_access\_key) | AWS secret access key (defaults to AWS\_SECRET\_ACCESS\_KEY env var or ~/.aws/credentials) | `string` | `null` | no |
| <a name="input_aws_session_token"></a> [aws\_session\_token](#input\_aws\_session\_token) | AWS session token for temporary credentials (defaults to AWS\_SESSION\_TOKEN env var) | `string` | `null` | no |
| <a name="input_common_tags"></a> [common\_tags](#input\_common\_tags) | Tags applied to all resources | `map(string)` | <pre>{<br/>  "Environment": "demo",<br/>  "ManagedBy": "terraform",<br/>  "Project": "tailscale-demo"<br/>}</pre> | no |
| <a name="input_instance_type"></a> [instance\_type](#input\_instance\_type) | EC2 instance type (ARM-based recommended for cost optimization) | `string` | `"t4g.nano"` | no |
| <a name="input_spot_max_price"></a> [spot\_max\_price](#input\_spot\_max\_price) | Maximum spot price per hour (empty string uses on-demand price) | `string` | `""` | no |
| <a name="input_tailscale_api_key"></a> [tailscale\_api\_key](#input\_tailscale\_api\_key) | Tailscale API key (defaults to TAILSCALE\_API\_KEY env var) | `string` | `null` | no |
| <a name="input_tailscale_tailnet"></a> [tailscale\_tailnet](#input\_tailscale\_tailnet) | Tailscale tailnet organization name (defaults to TAILSCALE\_TAILNET env var, e.g., yourorg.tailscale.net) | `string` | `null` | no |
| <a name="input_use_spot_instances"></a> [use\_spot\_instances](#input\_use\_spot\_instances) | Use spot instances for cost optimization (60-70% savings) | `bool` | `false` | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_verification_commands"></a> [verification\_commands](#output\_verification\_commands) | Commands to verify the deployment |
<!-- END_TF_DOCS -->
