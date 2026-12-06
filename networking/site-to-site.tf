variable "enable_site_to_site" {
  description = "Opt in to WireGuard cross-cloud routes and management rules; requires separately configured Linux bastion."
  type        = bool
  default     = false
  validation {
    condition     = !var.enable_site_to_site || (var.enable_linux_bastion_access && length(var.wireguard_client_cidrs) > 0)
    error_message = "Site-to-site requires Linux bastion rules and the peer public IPv4 /32 in wireguard_client_cidrs."
  }
}
variable "wireguard_network_interface_id" {
  description = "Existing optional Linux bastion ENI in this VPC; source/destination check must be disabled."
  type        = string
  default     = ""
  validation {
    condition     = !var.enable_site_to_site || can(regex("^eni-[0-9a-f]+$", var.wireguard_network_interface_id))
    error_message = "Supply the actual Linux bastion ENI when enabling site-to-site."
  }
}
resource "aws_route" "azure" {
  for_each               = var.enable_site_to_site ? { external = aws_route_table.external.id, internal = aws_route_table.internal.id } : {}
  route_table_id         = each.value
  destination_cidr_block = "172.16.0.0/16"
  network_interface_id   = var.wireguard_network_interface_id
}
locals {
  site_management = { for pair in setproduct(["internal-linux", "internal-windows"], ["172.16.0.10/32", "172.16.0.11/32"]) : "${pair[0]}-${pair[1]}" => { role = pair[0], cidr = pair[1] } }
}
resource "aws_vpc_security_group_ingress_rule" "site_management" {
  for_each          = var.enable_site_to_site ? local.site_management : {}
  security_group_id = aws_security_group.lab[each.value.role].id
  cidr_ipv4         = each.value.cidr
  ip_protocol       = "tcp"
  from_port         = each.value.role == "internal-linux" ? 22 : 3389
  to_port           = each.value.role == "internal-linux" ? 22 : 3389
}
resource "aws_vpc_security_group_ingress_rule" "site_transit" {
  for_each          = var.enable_site_to_site ? toset(["22", "3389"]) : toset([])
  security_group_id = aws_security_group.linux_bastion[0].id
  cidr_ipv4         = "172.17.0.10/32"
  ip_protocol       = "tcp"
  from_port         = tonumber(each.value)
  to_port           = tonumber(each.value)
}
