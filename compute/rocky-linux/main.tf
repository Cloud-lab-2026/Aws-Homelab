resource "aws_instance" "vm" {
  for_each                             = local.hosts
  ami                                  = each.value
  instance_type                        = var.instance_type
  subnet_id                            = local.network.subnet_ids["internal-linux"]
  vpc_security_group_ids               = [local.network.security_group_ids["internal-linux"]]
  private_ip                           = local.addresses[each.key]
  associate_public_ip_address          = false
  ipv6_address_count                   = 0
  key_name                             = aws_key_pair.lab.key_name
  get_password_data                    = false
  instance_initiated_shutdown_behavior = "stop"
  credit_specification { cpu_credits = "standard" }
  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }
  root_block_device {
    volume_type           = "gp3"
    volume_size           = 32
    encrypted             = true
    delete_on_termination = true
  }
  tags      = { Name = "${local.context.lab_name}-${each.key}" }
  user_data = "#cloud-config\nssh_pwauth: false\nruncmd:\n  - [systemctl, enable, --now, sshd]\n"
}
output "instance_ids" { value = { for k, v in aws_instance.vm : k => v.id } }
output "private_ipv4" { value = { for k, v in aws_instance.vm : k => v.private_ip } }
output "region" { value = local.context.region }
