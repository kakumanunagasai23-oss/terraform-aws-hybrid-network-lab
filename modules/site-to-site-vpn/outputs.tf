output "vpn_connection_id" {
  value = aws_vpn_connection.this.id
}

output "transit_gateway_attachment_id" {
  value = aws_vpn_connection.this.transit_gateway_attachment_id
}

output "tunnels" {
  description = "Everything the on-prem router needs, per tunnel"
  sensitive   = true
  value = [
    {
      aws_outside_ip = aws_vpn_connection.this.tunnel1_address
      aws_inside_ip  = aws_vpn_connection.this.tunnel1_vgw_inside_address
      cgw_inside_ip  = aws_vpn_connection.this.tunnel1_cgw_inside_address
      aws_bgp_asn    = aws_vpn_connection.this.tunnel1_bgp_asn
      preshared_key  = aws_vpn_connection.this.tunnel1_preshared_key
    },
    {
      aws_outside_ip = aws_vpn_connection.this.tunnel2_address
      aws_inside_ip  = aws_vpn_connection.this.tunnel2_vgw_inside_address
      cgw_inside_ip  = aws_vpn_connection.this.tunnel2_cgw_inside_address
      aws_bgp_asn    = aws_vpn_connection.this.tunnel2_bgp_asn
      preshared_key  = aws_vpn_connection.this.tunnel2_preshared_key
    },
  ]
}
