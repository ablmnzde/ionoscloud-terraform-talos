variable "enabled" {
  type        = bool
  description = "Whether to create the NLB resources."
  default     = true
}

variable "datacenter_id" {
  type        = string
  description = "IONOS datacenter ID."
}

variable "location" {
  type        = string
  description = "IONOS location for an optional reserved public IP block."
  default     = null
}

variable "name" {
  type        = string
  description = "NLB name."
}

variable "listener_lan_id" {
  type        = string
  description = "Listener LAN ID."
}

variable "target_lan_id" {
  type        = string
  description = "Target LAN ID."
}

variable "create_public_ipblock" {
  type        = bool
  description = "Whether to reserve a public IP block for the NLB."
  default     = false
}

variable "public_ipblock_name" {
  type        = string
  description = "Name of the reserved public IP block for the NLB."
  default     = null
}

variable "public_ipblock_size" {
  type        = number
  description = "Reserved public IP count for the NLB."
  default     = 1
}

variable "public_ips" {
  type        = list(string)
  description = "Reserved public IPs exposed by the NLB when not creating a block in-module."
  default     = []
}

variable "private_ips" {
  type        = list(string)
  description = "Private IPs assigned to the NLB."
  default     = []
}

variable "forwarding_rules" {
  type = list(object({
    name          = string
    algorithm     = string
    protocol      = string
    listener_ip   = string
    listener_port = number
    targets = list(object({
      ip             = string
      port           = number
      weight         = optional(number, 1)
      check          = optional(bool, true)
      check_interval = optional(number, 2000)
      maintenance    = optional(bool, false)
    }))
  }))
  description = "Forwarding rules and target definitions for the NLB."
  default     = []
}
