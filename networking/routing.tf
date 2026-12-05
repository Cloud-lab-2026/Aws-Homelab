resource "aws_internet_gateway" "lab" {
  vpc_id = aws_vpc.lab.id
  tags   = { Name = var.lab_name }
}
resource "aws_eip" "nat" {
  domain = "vpc"
  tags   = { Name = "${var.lab_name}-nat" }
}
resource "aws_nat_gateway" "lab" {
  allocation_id = aws_eip.nat.id
  subnet_id     = aws_subnet.lab["external"].id
  depends_on    = [aws_internet_gateway.lab]
  tags          = { Name = var.lab_name }
}
resource "aws_route_table" "external" {
  vpc_id = aws_vpc.lab.id
  tags   = { Name = "${var.lab_name}-external" }
}
resource "aws_route" "external_internet" {
  route_table_id         = aws_route_table.external.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.lab.id
}
resource "aws_route_table" "internal" {
  vpc_id = aws_vpc.lab.id
  tags   = { Name = "${var.lab_name}-internal" }
}
resource "aws_route" "internal_internet" {
  route_table_id         = aws_route_table.internal.id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = aws_nat_gateway.lab.id
}
resource "aws_route_table_association" "lab" {
  for_each       = local.subnets
  subnet_id      = aws_subnet.lab[each.key].id
  route_table_id = each.key == "external" ? aws_route_table.external.id : aws_route_table.internal.id
}
