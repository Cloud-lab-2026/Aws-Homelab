variable "lab_name" {
  description = "Unique lowercase label for this student's lab."
  type        = string
  default     = "security-lab"
  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{2,23}$", var.lab_name))
    error_message = "Use 3-24 lowercase letters, digits or hyphens, beginning with a letter."
  }
}

variable "owner" {
  description = "Student or team identifier for resource ownership and cost tracking."
  type        = string
  validation {
    condition     = length(trimspace(var.owner)) > 0
    error_message = "Provide a student or team identifier."
  }
}

variable "admin_cidrs" {
  description = "Trusted public IPv4 CIDRs allowed to manage the future bastion; empty disables inbound management."
  type        = set(string)
  default     = []
  validation {
    condition = alltrue([for cidr in var.admin_cidrs :
      can(cidrnetmask(cidr)) && try(tonumber(split("/", cidr)[1]) >= 24, false)
    ])
    error_message = "Use valid IPv4 CIDRs from /24 through /32; prefer an individual trusted IP/32."
  }
}

locals {
  subnets = {
    external         = "172.16.0.0/24"
    internal-linux   = "172.16.10.0/24"
    internal-windows = "172.16.20.0/24"
  }
  tags = {
    Project     = var.lab_name
    Owner       = var.owner
    Environment = "student-lab"
    ManagedBy   = "Terraform"
  }
}

variable "account_id" {
  description = "Explicit AWS account ID; provider refuses to use another account."
  type        = string
  validation {
    condition     = can(regex("^[0-9]{12}$", var.account_id))
    error_message = "Supply the 12-digit account ID returned by aws sts get-caller-identity."
  }
}
variable "region" {
  description = "AWS region."
  type        = string
  default     = "us-east-2"
}
variable "availability_zone" {
  description = "Optional AZ name; null selects the first available standard AZ in the region."
  type        = string
  default     = null
}

variable "admin_ipv6_cidrs" {
  description = "Trusted IPv6 administrator prefixes for jump-host RDP; prefer /128."
  type        = set(string)
  default     = []
  validation {
    condition     = alltrue([for cidr in var.admin_ipv6_cidrs : can(cidrhost(cidr, 0)) && strcontains(cidr, ":") && try(tonumber(split("/", cidr)[1]) >= 64, false)])
    error_message = "Use valid IPv6 CIDRs /64 or narrower; prefer /128."
  }
}
