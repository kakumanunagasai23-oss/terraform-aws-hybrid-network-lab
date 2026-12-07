# Transit Gateway with two route tables, a common hub-and-spoke design:
#
#   "core"   associated with shared services and on-prem (VPN).
#            Learns every attachment, so shared services and on-prem
#            can reach all VPCs.
#   "spokes" associated with workload VPCs. Learns only shared services
#            and on-prem, so spoke VPCs cannot talk to each other directly.
#
# Default association and propagation are turned off so every path is
# explicit in code.

resource "aws_ec2_transit_gateway" "this" {
  description                     = "${var.name} hub"
  amazon_side_asn                 = var.amazon_side_asn
  default_route_table_association = "disable"
  default_route_table_propagation = "disable"
  dns_support                     = "enable"
  vpn_ecmp_support                = "enable"

  tags = merge(var.tags, { Name = var.name })
}

resource "aws_ec2_transit_gateway_route_table" "core" {
  transit_gateway_id = aws_ec2_transit_gateway.this.id
  tags               = merge(var.tags, { Name = "${var.name}-core-rt" })
}

resource "aws_ec2_transit_gateway_route_table" "spokes" {
  transit_gateway_id = aws_ec2_transit_gateway.this.id
  tags               = merge(var.tags, { Name = "${var.name}-spokes-rt" })
}

resource "aws_ec2_transit_gateway_vpc_attachment" "this" {
  for_each = var.vpc_attachments

  transit_gateway_id                              = aws_ec2_transit_gateway.this.id
  vpc_id                                          = each.value.vpc_id
  subnet_ids                                      = each.value.subnet_ids
  transit_gateway_default_route_table_association = false
  transit_gateway_default_route_table_propagation = false

  tags = merge(var.tags, { Name = "${var.name}-${each.key}" })
}

# Association: which route table an attachment uses to forward traffic.
resource "aws_ec2_transit_gateway_route_table_association" "this" {
  for_each = var.vpc_attachments

  transit_gateway_attachment_id  = aws_ec2_transit_gateway_vpc_attachment.this[each.key].id
  transit_gateway_route_table_id = each.value.route_domain == "shared" ? aws_ec2_transit_gateway_route_table.core.id : aws_ec2_transit_gateway_route_table.spokes.id
}

# Propagation: every VPC is learned by the core table.
resource "aws_ec2_transit_gateway_route_table_propagation" "to_core" {
  for_each = var.vpc_attachments

  transit_gateway_attachment_id  = aws_ec2_transit_gateway_vpc_attachment.this[each.key].id
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.core.id
}

# Only shared services are learned by the spokes table.
resource "aws_ec2_transit_gateway_route_table_propagation" "shared_to_spokes" {
  for_each = { for k, v in var.vpc_attachments : k => v if v.route_domain == "shared" }

  transit_gateway_attachment_id  = aws_ec2_transit_gateway_vpc_attachment.this[each.key].id
  transit_gateway_route_table_id = aws_ec2_transit_gateway_route_table.spokes.id
}
