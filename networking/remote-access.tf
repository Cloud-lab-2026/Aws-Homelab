# Optional Linux bastion is documented, not provisioned by this repository.
variable "enable_linux_bastion_access" {
  description = "Enable firewall rules for an optional external Linux bastion at 172.17.0.11; does not create a VM."
  type        = bool
  default     = false
}
variable "wireguard_client_cidrs" {
  description = "Trusted public IPv4 clients for WireGuard UDP 51820; empty leaves WireGuard ingress closed."
  type        = set(string)
  default     = []
  validation {
    condition     = alltrue([for cidr in var.wireguard_client_cidrs : can(cidrnetmask(cidr)) && try(tonumber(split("/", cidr)[1]) >= 24, false)])
    error_message = "Use IPv4 /24 or narrower; prefer each client's public /32."
  }
}

resource "aws_security_group" "linux_bastion" {
  count       = var.enable_linux_bastion_access ? 1 : 0
  name_prefix = "${var.lab_name}-linux-bastion-"
  description = "Optional Linux VPN bastion; attach only to the external Linux bastion"
  vpc_id      = aws_vpc.lab.id
  tags        = { Name = "${var.lab_name}-linux-bastion" }
}
resource "aws_vpc_security_group_egress_rule" "linux_bastion" {
  count             = var.enable_linux_bastion_access ? 1 : 0
  security_group_id = aws_security_group.linux_bastion[0].id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}
resource "aws_vpc_security_group_ingress_rule" "wireguard" {
  for_each          = var.enable_linux_bastion_access ? var.wireguard_client_cidrs : toset([])
  security_group_id = aws_security_group.linux_bastion[0].id
  cidr_ipv4         = each.value
  ip_protocol       = "udp"
  from_port         = 51820
  to_port           = 51820
  description       = "Trusted WireGuard client"
}
resource "aws_vpc_security_group_ingress_rule" "linux_bastion_bootstrap" {
  count                        = var.enable_linux_bastion_access ? 1 : 0
  security_group_id            = aws_security_group.linux_bastion[0].id
  referenced_security_group_id = aws_security_group.lab["bastion"].id
  ip_protocol                  = "tcp"
  from_port                    = 22
  to_port                      = 22
}
resource "aws_vpc_security_group_ingress_rule" "linux_bastion_internal" {
  for_each                     = var.enable_linux_bastion_access ? { internal-linux = 22, internal-windows = 3389 } : {}
  security_group_id            = aws_security_group.lab[each.key].id
  referenced_security_group_id = aws_security_group.linux_bastion[0].id
  ip_protocol                  = "tcp"
  from_port                    = each.value
  to_port                      = each.value
}
output "linux_bastion_security_group_id" {
  description = "Attach only to the optional Linux bastion; null when disabled."
  value       = var.enable_linux_bastion_access ? aws_security_group.linux_bastion[0].id : null
}
