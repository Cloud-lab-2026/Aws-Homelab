resource "aws_instance" "vm" {
  for_each                             = local.hosts
  ami                                  = each.value
  instance_type                        = var.instance_type
  subnet_id                            = local.network.subnet_ids["external"]
  vpc_security_group_ids               = [local.network.security_group_ids["bastion"]]
  private_ip                           = local.addresses[each.key]
  associate_public_ip_address          = true
  ipv6_address_count                   = 1
  key_name                             = aws_key_pair.lab.key_name
  get_password_data                    = true
  instance_initiated_shutdown_behavior = "stop"
  credit_specification { cpu_credits = "standard" }
  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }
  root_block_device {
    volume_type           = "gp3"
    volume_size           = 128
    encrypted             = true
    delete_on_termination = true
  }
  tags      = { Name = "${local.context.lab_name}-${each.key}" }
  user_data = file("${path.module}/bootstrap.ps1")
  lifecycle {
    precondition {
      condition     = local.context.admin_access_configured
      error_message = "Configure trusted admin CIDRs in networking before deploying the public jump host."
    }
  }
}
output "instance_ids" { value = { for k, v in aws_instance.vm : k => v.id } }
output "private_ipv4" { value = { for k, v in aws_instance.vm : k => v.private_ip } }
output "region" { value = local.context.region }
output "public_ipv4" { value = aws_instance.vm["jump"].public_ip }
output "public_ipv6" { value = aws_instance.vm["jump"].ipv6_addresses }
