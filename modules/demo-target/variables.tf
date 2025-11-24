variable "enable_ssm" {
  description = "Enable SSM for emergency access"
  type        = bool
  default     = true
}

variable "instance_type" {
  description = "EC2 instance type (ARM-based recommended for cost optimization)"
  type        = string
  default     = "t4g.nano"
}

variable "name" {
  description = "Name identifier for the demo target instance"
  type        = string
  default     = "demo-target"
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

variable "use_spot_instance" {
  description = "Use spot instance for cost optimization"
  type        = bool
  default     = true
}

variable "vpc_cidr" {
  description = "VPC CIDR block - only traffic from this range can access the demo target"
  type        = string
}

variable "vpc_id" {
  description = "VPC ID for security group creation"
  type        = string
}
