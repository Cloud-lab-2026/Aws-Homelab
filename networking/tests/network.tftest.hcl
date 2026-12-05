# Mock provider: these tests never contact AWS or provision resources.
mock_provider "aws" {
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
    condition     = aws_route.external_internet.gateway_id == aws_internet_gateway.lab.id && aws_route.internal_internet.nat_gateway_id == aws_nat_gateway.lab.id && aws_nat_gateway.lab.subnet_id == aws_subnet.lab["external"].id && aws_route_table_association.lab["external"].route_table_id == aws_route_table.external.id && aws_route_table_association.lab["internal-linux"].route_table_id == aws_route_table.internal.id && aws_route_table_association.lab["internal-windows"].route_table_id == aws_route_table.internal.id
    error_message = "External must route through IGW and internal subnets through external NAT."
  }
  assert {
    condition     = length(aws_vpc_security_group_ingress_rule.admin_bastion) == 0 && alltrue([for r in aws_vpc_security_group_ingress_rule.bastion_internal : r.referenced_security_group_id == aws_security_group.lab["bastion"].id]) && aws_vpc_security_group_ingress_rule.bastion_internal["internal-linux"].from_port == 22 && aws_vpc_security_group_ingress_rule.bastion_internal["internal-windows"].from_port == 3389
    error_message = "Only bastion SG members may initiate internal SSH/RDP; admin defaults must remain closed."
  }
  assert {
    condition     = length(aws_vpc_security_group_egress_rule.internet) == 3 && alltrue([for r in aws_vpc_security_group_egress_rule.internet : r.cidr_ipv4 == "0.0.0.0/0" && r.ip_protocol == "-1"])
    error_message = "All three roles must have outbound IPv4 access."
  }
}
run "trusted_admin" {
  command = plan
  variables { admin_cidrs = ["203.0.113.10/32"] }
  assert {
    condition     = length(aws_vpc_security_group_ingress_rule.admin_bastion) == 2 && alltrue([for r in aws_vpc_security_group_ingress_rule.admin_bastion : r.cidr_ipv4 == "203.0.113.10/32"])
    error_message = "Only the configured trusted range may enter the bastion."
  }
}
run "reject_world_open_admin" {
  command = plan
  variables { admin_cidrs = ["0.0.0.0/0"] }
  expect_failures = [var.admin_cidrs]
}
