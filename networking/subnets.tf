resource "aws_subnet" "lab" {
  for_each                = local.subnets
  vpc_id                  = aws_vpc.lab.id
  cidr_block              = each.value
  availability_zone       = coalesce(var.availability_zone, sort(data.aws_availability_zones.available.names)[0])
  map_public_ip_on_launch = false
  tags                    = { Name = "${var.lab_name}-${each.key}" }
}
