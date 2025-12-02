resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true
  tags = {
    Name = "${var.project}-vpc"
  }
}

data "aws_availability_zones" "available" {}

resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.main.id
  tags   = { Name = "${var.project}-igw" }
}

locals {
  public_subnet_ids  = [for k in sort(keys(aws_subnet.public)) : aws_subnet.public[k].id]
  private_subnet_ids = [for k in sort(keys(aws_subnet.private)) : aws_subnet.private[k].id]
}

resource "aws_subnet" "public" {
  for_each                = { for idx, cidr in var.public_subnets : idx => cidr }
  vpc_id                  = aws_vpc.main.id
  cidr_block              = each.value
  availability_zone       = data.aws_availability_zones.available.names[tonumber(each.key)]
  map_public_ip_on_launch = true
  tags                    = { Name = "${var.project}-public-${each.key}" }
}

resource "aws_subnet" "private" {
  for_each          = { for idx, cidr in var.private_subnets : idx => cidr }
  vpc_id            = aws_vpc.main.id
  cidr_block        = each.value
  availability_zone = data.aws_availability_zones.available.names[tonumber(each.key)]
  tags              = { Name = "${var.project}-private-${each.key}" }
}

resource "aws_eip" "nat" {
  count      = var.enable_nat_gateway ? (var.multi_az_nat ? length(local.public_subnet_ids) : 1) : 0
  domain     = "vpc"
  depends_on = [aws_internet_gateway.igw]
  tags       = { Name = "${var.project}-nat-eip-${count.index}" }
}

resource "aws_nat_gateway" "nat" {
  count         = var.enable_nat_gateway ? (var.multi_az_nat ? length(local.public_subnet_ids) : 1) : 0
  allocation_id = aws_eip.nat[count.index].id
  subnet_id     = local.public_subnet_ids[var.multi_az_nat ? count.index : 0]
  tags          = { Name = "${var.project}-nat-${count.index}" }
  depends_on    = [aws_internet_gateway.igw]
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id
  tags   = { Name = "${var.project}-public-rt" }
}

resource "aws_route" "public_inet" {
  route_table_id         = aws_route_table.public.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.igw.id
}

resource "aws_route_table_association" "public" {
  for_each       = aws_subnet.public
  subnet_id      = each.value.id
  route_table_id = aws_route_table.public.id
}

resource "aws_route_table" "private" {
  count  = var.multi_az_nat ? 0 : 1
  vpc_id = aws_vpc.main.id
  tags   = { Name = "${var.project}-private-rt" }
}

resource "aws_route" "private_nat" {
  count                  = (var.enable_nat_gateway && !var.multi_az_nat) ? 1 : 0
  route_table_id         = aws_route_table.private[0].id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = aws_nat_gateway.nat[0].id
}

resource "aws_route_table_association" "private" {
  for_each       = var.multi_az_nat ? {} : aws_subnet.private
  subnet_id      = each.value.id
  route_table_id = aws_route_table.private[0].id
}

# Per-AZ private route tables when multi_az_nat is enabled
resource "aws_route_table" "private_az" {
  count  = var.multi_az_nat ? length(local.private_subnet_ids) : 0
  vpc_id = aws_vpc.main.id
  tags   = { Name = "${var.project}-private-rt-${count.index}" }
}

resource "aws_route" "private_nat_az" {
  count                  = var.multi_az_nat ? length(local.private_subnet_ids) : 0
  route_table_id         = aws_route_table.private_az[count.index].id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = aws_nat_gateway.nat[count.index].id
}

resource "aws_route_table_association" "private_az" {
  count          = var.multi_az_nat ? length(local.private_subnet_ids) : 0
  subnet_id      = local.private_subnet_ids[count.index]
  route_table_id = aws_route_table.private_az[count.index].id
}
