variable "aws_access_key_id" {
  description = "AWS access key ID (defaults to AWS_ACCESS_KEY_ID env var or ~/.aws/credentials)"
  type        = string
  default     = null
  sensitive   = true
}

variable "aws_profile" {
  description = "AWS profile name (defaults to AWS_PROFILE env var or 'default' profile)"
  type        = string
  default     = null
}

variable "aws_region" {
  description = "AWS region for deployment (defaults to AWS_REGION or AWS_DEFAULT_REGION env var, or ~/.aws/config)"
  type        = string
  default     = null
}

variable "aws_secret_access_key" {
  description = "AWS secret access key (defaults to AWS_SECRET_ACCESS_KEY env var or ~/.aws/credentials)"
  type        = string
  default     = null
  sensitive   = true
}

variable "aws_session_token" {
  description = "AWS session token for temporary credentials (defaults to AWS_SESSION_TOKEN env var)"
  type        = string
  default     = null
  sensitive   = true
}

variable "common_tags" {
  description = "Tags applied to all resources"
  type        = map(string)
  default = {
    Project     = "tailscale-demo"
    ManagedBy   = "terraform"
    Environment = "demo"
  }
}

variable "deploy_demo_target" {
  description = "Deploy a demo target instance to demonstrate subnet router connectivity (no Tailscale installed)"
  type        = bool
  default     = true
}

variable "instance_type" {
  description = "EC2 instance type (ARM-based recommended for cost optimization)"
  type        = string
  default     = "t4g.nano"
}

variable "spot_max_price" {
  description = "Maximum spot price per hour (empty string uses on-demand price)"
  type        = string
  default     = ""
}

variable "tailscale_api_key" {
  description = "Tailscale API key (defaults to TAILSCALE_API_KEY env var)"
  type        = string
  default     = null
  sensitive   = true
}

variable "tailscale_tailnet" {
  description = "Tailscale tailnet organization name (defaults to TAILSCALE_TAILNET env var, e.g., yourorg.tailscale.net)"
  type        = string
  default     = null
}

variable "use_spot_instances" {
  description = "Use spot instances for cost optimization (60-70% savings)"
  type        = bool
  default     = false
}
