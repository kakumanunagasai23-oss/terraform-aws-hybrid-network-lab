output "transit_gateway_id" {
  value = aws_ec2_transit_gateway.this.id
}

output "amazon_side_asn" {
  value = aws_ec2_transit_gateway.this.amazon_side_asn
}

output "core_route_table_id" {
  value = aws_ec2_transit_gateway_route_table.core.id
}

output "spokes_route_table_id" {
  value = aws_ec2_transit_gateway_route_table.spokes.id
}

output "vpc_attachment_ids" {
  value = { for k, v in aws_ec2_transit_gateway_vpc_attachment.this : k => v.id }
}
