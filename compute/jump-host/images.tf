data "aws_ami" "os" {
  most_recent = true
  owners      = ["amazon"]
  filter {
    name   = "name"
    values = ["Windows_Server-2022-English-Full-Base-*"]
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
variable "ami_id" {
  type    = string
  default = null
}
locals {
  hosts     = { jump = coalesce(var.ami_id, data.aws_ami.os.id) }
  addresses = { jump = "172.17.0.10" }
}
