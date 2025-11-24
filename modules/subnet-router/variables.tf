variable "advertised_routes" {
  description = "CIDR blocks to advertise (comma-separated)"
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t4g.nano"
}

variable "spot_max_price" {
  description = "Maximum spot price (empty for on-demand price)"
  type        = string
  default     = ""
}

variable "subnet_id" {
  description = "Subnet ID for instance placement"
  type        = string
}

variable "tags" {
  description = "Tags to apply to resources"
  type        = map(string)
  default     = {}
}

variable "tailscale_auth_key" {
  description = "Tailscale ephemeral auth key for subnet router"
  type        = string
  sensitive   = true
}

variable "use_spot_instance" {
  description = "Use spot instance for cost optimization"
  type        = bool
  default     = true
}

variable "vpc_cidr" {
  description = "VPC CIDR block to advertise and route"
  type        = string
}

variable "vpc_id" {
  description = "VPC ID for security group creation"
  type        = string
}
