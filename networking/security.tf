resource "aws_security_group" "lab" {
  for_each    = toset(["bastion", "internal-linux", "internal-windows"])
  name_prefix = "${var.lab_name}-${each.key}-"
  description = "${each.key} management access for student lab"
  vpc_id      = aws_vpc.lab.id
  tags        = { Name = "${var.lab_name}-${each.key}" }
}
resource "aws_vpc_security_group_egress_rule" "internet" {
  for_each          = aws_security_group.lab
  security_group_id = each.value.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
  description       = "Allow outbound IPv4 traffic"
}
locals {
  admin_rules = { for rule in setproduct(var.admin_cidrs, toset(["3389"])) :
    "${rule[0]}-${rule[1]}" => { cidr = rule[0], port = tonumber(rule[1]) }
  }
}
resource "aws_vpc_security_group_ingress_rule" "admin_bastion" {
  for_each          = local.admin_rules
  security_group_id = aws_security_group.lab["bastion"].id
  cidr_ipv4         = each.value.cidr
  ip_protocol       = "tcp"
  from_port         = each.value.port
  to_port           = each.value.port
  description       = "Trusted admin to future bastion"
}
resource "aws_vpc_security_group_ingress_rule" "bastion_internal" {
  for_each                     = { internal-linux = 22, internal-windows = 3389 }
  security_group_id            = aws_security_group.lab[each.key].id
  referenced_security_group_id = aws_security_group.lab["bastion"].id
  ip_protocol                  = "tcp"
  from_port                    = each.value
  to_port                      = each.value
  description                  = "Management from bastion only"
}

resource "aws_vpc_security_group_ingress_rule" "admin_bastion_ipv6" {
  for_each          = var.admin_ipv6_cidrs
  security_group_id = aws_security_group.lab["bastion"].id
  cidr_ipv6         = each.value
  ip_protocol       = "tcp"
  from_port         = 3389
  to_port           = 3389
  description       = "Trusted IPv6 administrator RDP"
}
resource "aws_vpc_security_group_egress_rule" "bastion_ipv6" {
  security_group_id = aws_security_group.lab["bastion"].id
  cidr_ipv6         = "::/0"
  ip_protocol       = "-1"
}
