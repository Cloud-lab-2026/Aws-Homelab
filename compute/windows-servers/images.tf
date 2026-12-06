variable "enabled_servers" {
  type    = set(string)
  default = ["2019", "2022", "2025"]
  validation {
    condition     = length(setsubtract(var.enabled_servers, toset(["2019", "2022", "2025"]))) == 0
    error_message = "Supported servers: 2019, 2022, 2025."
  }
}
variable "ami_ids" {
  type        = map(string)
  default     = {}
  description = "Optional AMI pins keyed by 2019/2022/2025."
}
data "aws_ami" "os" {
  for_each    = var.enabled_servers
  most_recent = true
  owners      = ["amazon"]
  filter {
    name   = "name"
    values = ["Windows_Server-${each.key}-English-Full-Base-*"]
  }
  filter {
    name   = "architecture"
    values = ["x86_64"]
  }
  filter {
    name   = "root-device-type"
    values = ["ebs"]
  }
}
locals {
  hosts     = { for year in var.enabled_servers : year => lookup(var.ami_ids, year, data.aws_ami.os[year].id) }
  addresses = { "2019" = "172.17.20.19", "2022" = "172.17.20.22", "2025" = "172.17.20.25" }
}
