variable "enabled" {
  type        = bool
  description = "Whether to create the NAT gateway resources."
  default     = true
}

variable "datacenter_id" {
  type        = string
  description = "IONOS datacenter ID."
}

variable "location" {
  type        = string
  description = "IONOS datacenter location used for the public IP block."
}

variable "name" {
  type        = string
  description = "Managed NAT gateway name."
}

variable "public_ipblock_name" {
  type        = string
  description = "Name of the reserved public IP block for the NAT gateway."
}

variable "public_ipblock_size" {
  type        = number
  description = "Reserved public IP count for the NAT gateway."
  default     = 1
}

variable "private_lan_id" {
  type        = string
  description = "Private LAN ID."
}

variable "private_gateway_ip" {
  type        = string
  description = "Private gateway IPv4 used by nodes."
}

variable "private_lan_cidr" {
  type        = string
  description = "Private LAN CIDR."
}

variable "target_subnet" {
  type        = string
  description = "Target subnet for the NAT SNAT rule."
  default     = "0.0.0.0/0"
}
