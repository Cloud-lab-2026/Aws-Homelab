resource "aws_subnet" "lab" {
  for_each                        = local.subnets
  vpc_id                          = aws_vpc.lab.id
  cidr_block                      = each.value
  availability_zone               = coalesce(var.availability_zone, sort(data.aws_availability_zones.available.names)[0])
  map_public_ip_on_launch         = false
  ipv6_cidr_block                 = each.key == "external" ? cidrsubnet(aws_vpc.lab.ipv6_cidr_block, 8, 0) : null
  assign_ipv6_address_on_creation = false
  tags                            = { Name = "${var.lab_name}-${each.key}" }
}
