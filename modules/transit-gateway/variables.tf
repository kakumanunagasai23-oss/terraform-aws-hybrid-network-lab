variable "name" {
  type = string
}

variable "amazon_side_asn" {
  description = "BGP ASN on the AWS side of the TGW (private range 64512-65534)"
  type        = number
  default     = 64512
}

variable "vpc_attachments" {
  description = <<-EOT
    VPCs to attach. route_domain picks the TGW route table:
      "shared" - shared services, reachable by everyone
      "spoke"  - workload VPCs, isolated from each other
  EOT
  type = map(object({
    vpc_id       = string
    subnet_ids   = list(string)
    route_domain = string
  }))

  validation {
    condition     = alltrue([for a in values(var.vpc_attachments) : contains(["shared", "spoke"], a.route_domain)])
    error_message = "route_domain must be \"shared\" or \"spoke\"."
  }
}

variable "tags" {
  type    = map(string)
  default = {}
}
