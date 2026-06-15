variable "name" {
  type        = string
  description = "Bastion server name and hostname."
}

variable "datacenter_id" {
  type        = string
  description = "IONOS datacenter ID."
}

variable "public_lan_id" {
  type        = string
  description = "Public LAN ID."
}

variable "private_lan_id" {
  type        = string
  description = "Private LAN ID."
}

variable "pxe_lan_id" {
  type        = string
  description = "Optional PXE LAN ID."
  default     = null
}

variable "public_ip_dhcp" {
  type        = bool
  description = "Whether the public NIC should use DHCP."
  default     = true
}

variable "private_ip" {
  type        = string
  description = "Private IPv4 assigned to the bastion private NIC."
}

variable "private_mac" {
  type        = string
  description = "Fixed MAC address for the bastion private NIC."
}

variable "pxe_ip" {
  type        = string
  description = "Optional bastion IPv4 on the PXE LAN."
  default     = null
}

variable "pxe_mac" {
  type        = string
  description = "Optional fixed MAC address for the bastion PXE NIC."
  default     = null
}

variable "create_pxe_nic" {
  type        = bool
  description = "Whether to attach a PXE NIC to the bastion."
  default     = false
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
}

variable "ssh_keys" {
  type        = list(string)
  description = "SSH public keys."
  default     = []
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
  description = "Cloud-init payload."
  default     = null
}
