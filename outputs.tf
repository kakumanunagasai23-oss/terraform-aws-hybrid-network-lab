output "vpc_ids" {
  value = { for k, v in module.vpc : k => v.vpc_id }
}

output "transit_gateway_id" {
  value = module.tgw.transit_gateway_id
}

output "tgw_route_tables" {
  value = {
    core   = module.tgw.core_route_table_id
    spokes = module.tgw.spokes_route_table_id
  }
}

output "vpn_connection_id" {
  value = var.enable_vpn ? module.vpn[0].vpn_connection_id : null
}

output "onprem_router_config" {
  description = "Cisco IOS-XE config for the on-prem side of the VPN"
  value       = local.onprem_router_config
  sensitive   = true
}
