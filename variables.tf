variable "region" {
  description = "AWS region for the lab"
  type        = string
  default     = "us-east-1"
}

variable "project" {
  description = "Name prefix for all resources"
  type        = string
  default     = "hybrid-lab"
}

variable "az_count" {
  description = "How many availability zones to use (2 is enough for a lab)"
  type        = number
  default     = 2

  validation {
    condition     = var.az_count >= 1 && var.az_count <= 3
    error_message = "az_count must be between 1 and 3."
  }
}

variable "vpcs" {
  description = "VPCs to build. route_domain is \"shared\" or \"spoke\"."
  type = map(object({
    cidr_block   = string
    route_domain = string
    public       = optional(bool, false)
  }))
  default = {
    shared = { cidr_block = "10.10.0.0/16", route_domain = "shared", public = true }
    app    = { cidr_block = "10.20.0.0/16", route_domain = "spoke" }
    data   = { cidr_block = "10.30.0.0/16", route_domain = "spoke" }
  }
}

variable "cloud_summary_cidr" {
  description = "Summary covering all VPCs. VPC route tables send this to the TGW."
  type        = string
  default     = "10.0.0.0/11"
}

variable "onprem_cidrs" {
  description = "On-prem networks, routed to the TGW from every VPC"
  type        = list(string)
  default     = ["192.168.0.0/16"]
}

variable "amazon_side_asn" {
  description = "BGP ASN of the Transit Gateway"
  type        = number
  default     = 64512
}

variable "enable_vpn" {
  description = "Build the Site-to-Site VPN. Needs onprem_public_ip."
  type        = bool
  default     = false
}

variable "onprem_public_ip" {
  description = "Public IP of your on-prem / lab router (for example a CSR1000v or Catalyst 8000v)"
  type        = string
  default     = null

  validation {
    condition     = var.onprem_public_ip == null || can(cidrhost("${var.onprem_public_ip}/32", 0))
    error_message = "onprem_public_ip must be an IPv4 address."
  }
}

variable "onprem_bgp_asn" {
  description = "BGP ASN of the on-prem router"
  type        = number
  default     = 65010
}
