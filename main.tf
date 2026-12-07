# Hybrid cloud network lab:
#   3 VPCs (shared services + 2 workload spokes) on a Transit Gateway,
#   segmented with two TGW route tables, plus an optional Site-to-Site
#   VPN with BGP to an on-prem router.

data "aws_availability_zones" "available" {
  state = "available"
}

locals {
  azs = slice(data.aws_availability_zones.available.names, 0, var.az_count)
}

module "vpc" {
  source   = "./modules/vpc"
  for_each = var.vpcs

  name                  = "${var.project}-${each.key}"
  cidr_block            = each.value.cidr_block
  azs                   = local.azs
  create_public_subnets = each.value.public
}

module "tgw" {
  source = "./modules/transit-gateway"

  name            = "${var.project}-tgw"
  amazon_side_asn = var.amazon_side_asn

  vpc_attachments = {
    for k, v in var.vpcs : k => {
      vpc_id       = module.vpc[k].vpc_id
      subnet_ids   = module.vpc[k].tgw_subnet_ids
      route_domain = v.route_domain
    }
  }
}

module "vpn" {
  source = "./modules/site-to-site-vpn"
  count  = var.enable_vpn ? 1 : 0

  name                  = var.project
  transit_gateway_id    = module.tgw.transit_gateway_id
  customer_gateway_ip   = var.onprem_public_ip
  customer_bgp_asn      = var.onprem_bgp_asn
  core_route_table_id   = module.tgw.core_route_table_id
  spokes_route_table_id = module.tgw.spokes_route_table_id
}

# VPC side: send the cloud summary and on-prem networks to the TGW.
# The TGW route tables then decide what is actually reachable.
locals {
  tgw_routes = merge([
    for vpc_key in keys(var.vpcs) : {
      for cidr in concat([var.cloud_summary_cidr], var.onprem_cidrs) :
      "${vpc_key}|${cidr}" => { vpc_key = vpc_key, cidr = cidr }
    }
  ]...)
}

resource "aws_route" "to_tgw" {
  for_each = local.tgw_routes

  route_table_id         = module.vpc[each.value.vpc_key].private_route_table_id
  destination_cidr_block = each.value.cidr
  transit_gateway_id     = module.tgw.transit_gateway_id

  # The attachment must exist before the route works.
  depends_on = [module.tgw]
}

# Rendered config for the on-prem Cisco router (contains the PSKs, so it is
# a sensitive output: terraform output -raw onprem_router_config)
locals {
  onprem_router_config = var.enable_vpn ? templatefile("${path.module}/templates/cisco_ios_xe_vpn.tftpl", {
    tunnels        = module.vpn[0].tunnels
    onprem_bgp_asn = var.onprem_bgp_asn
    onprem_cidrs   = var.onprem_cidrs
  }) : ""
}
