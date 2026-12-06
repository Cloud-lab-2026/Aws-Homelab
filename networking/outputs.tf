output "vpc_id" { value = aws_vpc.lab.id }
output "subnet_ids" { value = { for name, subnet in aws_subnet.lab : name => subnet.id } }
output "security_group_ids" { value = { for name, group in aws_security_group.lab : name => group.id } }
output "availability_zone" { value = aws_subnet.lab["external"].availability_zone }
output "route_table_ids" {
  value = { external = aws_route_table.external.id, internal = aws_route_table.internal.id }
}

output "compute_context" {
  value = {
    account_id              = var.account_id
    region                  = var.region
    lab_name                = var.lab_name
    tags                    = local.tags
    admin_access_configured = length(var.admin_cidrs) + length(var.admin_ipv6_cidrs) > 0
  }
}
