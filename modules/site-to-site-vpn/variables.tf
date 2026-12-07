variable "name" {
  type = string
}

variable "transit_gateway_id" {
  type = string
}

variable "customer_gateway_ip" {
  description = "Public IP of the on-prem router (your lab CSR / home router)"
  type        = string
}

variable "customer_bgp_asn" {
  description = "BGP ASN of the on-prem router"
  type        = number
  default     = 65010
}

variable "tunnel_inside_cidrs" {
  description = "Two /30s from 169.254.0.0/16 for the tunnel interfaces"
  type        = list(string)
  default     = ["169.254.10.0/30", "169.254.11.0/30"]
}

variable "core_route_table_id" {
  description = "TGW route table the VPN is associated with (sees all VPCs)"
  type        = string
}

variable "spokes_route_table_id" {
  description = "TGW route table that should learn on-prem routes"
  type        = string
}

variable "tags" {
  type    = map(string)
  default = {}
}
