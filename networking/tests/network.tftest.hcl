# Mock provider: these tests never contact AWS or provision resources.
mock_provider "aws" {
  mock_resource "aws_vpc" { defaults = { ipv6_cidr_block = "2600:1f16:abcd:1200::/56" } }
  mock_data "aws_availability_zones" {
    defaults = { names = ["us-east-2a", "us-east-2b"] }
  }
}
variables {
  account_id = "123456789012"
  owner      = "test"
}
run "routing_and_management_boundaries" {
  command = apply
  assert {
    condition     = length(aws_subnet.lab) == 3 && alltrue([for s in aws_subnet.lab : s.map_public_ip_on_launch == false])
    error_message = "Exactly three subnets should exist and public IP allocation must be explicit."
  }
  assert {
    condition     = aws_route.external_internet.gateway_id == aws_internet_gateway.lab.id && aws_route_table_association.lab["external"].route_table_id == aws_route_table.external.id && aws_route_table_association.lab["internal-linux"].route_table_id == aws_route_table.internal.id && aws_route_table_association.lab["internal-windows"].route_table_id == aws_route_table.internal.id
    error_message = "External must use IGW; internal subnets must retain their separate route table."
  }
  assert {
    condition     = length(aws_vpc_security_group_ingress_rule.admin_bastion) == 0 && alltrue([for r in aws_vpc_security_group_ingress_rule.bastion_internal : r.referenced_security_group_id == aws_security_group.lab["bastion"].id]) && aws_vpc_security_group_ingress_rule.bastion_internal["internal-linux"].from_port == 22 && aws_vpc_security_group_ingress_rule.bastion_internal["internal-windows"].from_port == 3389
    error_message = "Only bastion SG members may initiate internal SSH/RDP; admin defaults must remain closed."
  }
  assert {
    condition     = length(aws_vpc_security_group_egress_rule.internet) == 3 && alltrue([for r in aws_vpc_security_group_egress_rule.internet : r.cidr_ipv4 == "0.0.0.0/0" && r.ip_protocol == "-1"])
    error_message = "All three roles must permit outbound IPv4 at the security-group layer; routing is separate."
  }
}
run "trusted_admin" {
  command = plan
  variables { admin_cidrs = ["203.0.113.10/32"] }
  assert {
    condition     = length(aws_vpc_security_group_ingress_rule.admin_bastion) == 1 && alltrue([for r in aws_vpc_security_group_ingress_rule.admin_bastion : r.cidr_ipv4 == "203.0.113.10/32"])
    error_message = "Only the configured trusted range may enter the bastion."
  }
}
run "reject_world_open_admin" {
  command = plan
  variables { admin_cidrs = ["0.0.0.0/0"] }
  expect_failures = [var.admin_cidrs]
}

run "reject_world_open_ipv6" {
  command = plan
  variables { admin_ipv6_cidrs = ["::/0"] }
  expect_failures = [var.admin_ipv6_cidrs]
}
