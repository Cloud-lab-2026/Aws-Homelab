data "aws_ami" "os" {
  most_recent = true
  owners      = ["792107900819"]
  filter {
    name   = "name"
    values = ["Rocky-9-EC2-Base-*.x86_64"]
  }
  filter {
    name   = "architecture"
    values = ["x86_64"]
  }
  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
  filter {
    name   = "root-device-type"
    values = ["ebs"]
  }
}
variable "ami_id" {
  type        = string
  default     = null
  description = "Optional pinned Rocky 9 x86-64 AMI from the official publisher."
}
variable "enabled_servers" {
  type    = set(string)
  default = ["rocky01", "rocky02", "rocky03"]
  validation {
    condition     = length(setsubtract(var.enabled_servers, toset(["rocky01", "rocky02", "rocky03"]))) == 0
    error_message = "Use rocky01, rocky02 and/or rocky03."
  }
}
locals {
  hosts     = { for name in var.enabled_servers : name => coalesce(var.ami_id, data.aws_ami.os.id) }
  addresses = { rocky01 = "172.16.10.11", rocky02 = "172.16.10.12", rocky03 = "172.16.10.13" }
}
