variable "name" {
  description = "Name prefix for every resource in this VPC"
  type        = string
}

variable "cidr_block" {
  description = "VPC CIDR, for example 10.20.0.0/16"
  type        = string
}

variable "azs" {
  description = "Availability zones to spread subnets across"
  type        = list(string)
}

variable "create_public_subnets" {
  description = "Create public subnets and an internet gateway (shared services VPC only)"
  type        = bool
  default     = false
}

variable "tags" {
  description = "Tags added to every resource"
  type        = map(string)
  default     = {}
}
