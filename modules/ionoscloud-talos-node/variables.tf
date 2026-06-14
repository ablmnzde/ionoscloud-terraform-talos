variable "name" {
  type        = string
  description = "Server name and hostname."
}

variable "datacenter_id" {
  type        = string
  description = "IONOS datacenter ID."
}

variable "cores" {
  type        = number
  description = "CPU core count."
}

variable "ram" {
  type        = number
  description = "RAM in MiB."
}

variable "cpu_family" {
  type        = string
  description = "CPU family."
}

variable "image_name" {
  type        = string
  description = "Boot image name."
}

variable "image_password" {
  type        = string
  description = "Boot image password."
  default     = null
}

variable "ssh_keys" {
  type        = list(string)
  description = "SSH public keys."
  default     = null
}

variable "volume_size" {
  type        = number
  description = "Boot volume size in GiB."
}

variable "disk_type" {
  type        = string
  description = "Boot volume disk type."
}

variable "user_data" {
  type        = string
  description = "Cloud-init or NoCloud payload."
  default     = null
}

variable "private_lan_id" {
  type        = string
  description = "Private LAN ID."
}

variable "private_ips" {
  type        = list(string)
  description = "Private NIC IPs."
  default     = []
}

variable "create_private_nic" {
  type        = bool
  description = "Whether to create the private NIC."
  default     = true
}
