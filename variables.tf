variable "dc_location" {
  type        = string
  description = "IONOS datacenter location."
  default     = "de/fra"
}

variable "dc_name" {
  type        = string
  description = "Datacenter name."
  default     = "TalosDC"
}

variable "public_lan_name" {
  type        = string
  description = "Public LAN name."
  default     = "public-lan"
}

variable "private_lan_name" {
  type        = string
  description = "Private LAN name."
  default     = "private-lan"
}

variable "pxe_lan_name" {
  type        = string
  description = "Optional isolated PXE LAN name."
  default     = "pxe-lan"
}

variable "private_lan_cidr" {
  type        = string
  description = "Private LAN CIDR."
  default     = "10.10.0.0/24"
}

variable "pxe_lan_cidr" {
  type        = string
  description = "PXE LAN CIDR."
  default     = "10.20.0.0/24"
}

variable "create_pxe_lan" {
  type        = bool
  description = "Create an isolated PXE LAN."
  default     = false
}

variable "pxe_worker_names" {
  type        = list(string)
  description = "Workers that should receive a PXE NIC."
  default     = []
}

variable "pxe_boot_only_worker_names" {
  type        = list(string)
  description = "Workers that should temporarily skip the regular private NIC."
  default     = []
}

variable "pxe_bastion_ip" {
  type        = string
  description = "Bastion IP on the PXE LAN."
  default     = "10.20.0.5"
}

variable "pxe_bastion_mac" {
  type        = string
  description = "Bastion MAC on the PXE LAN."
  default     = "02:01:10:20:00:05"
}

variable "public_ipblock_size" {
  type        = number
  description = "Reserved public IP count for the optional API NLB."
  default     = 1
}

variable "create_public_ipblock" {
  type        = bool
  description = "Create a reserved public IP block for the API NLB."
  default     = false
}

variable "create_k8s_api_nlb" {
  type        = bool
  description = "Create a public NLB for the Kubernetes API."
  default     = false
}

variable "create_ingress_nlb" {
  type        = bool
  description = "Create a public ingress NLB."
  default     = false
}

variable "create_nat_gateway" {
  type        = bool
  description = "Create a managed NAT gateway for private node egress."
  default     = true
}

variable "nat_gateway_name" {
  type        = string
  description = "Managed NAT gateway name."
  default     = "talos-nat-gateway"
}

variable "nat_gateway_ipblock_size" {
  type        = number
  description = "Reserved public IP count for the NAT gateway."
  default     = 1
}

variable "nat_gateway_private_ip" {
  type        = string
  description = "Private gateway IP used by nodes."
  default     = "10.10.0.254"
}

variable "nat_gateway_target_subnet" {
  type        = string
  description = "Target subnet for the NAT SNAT rule."
  default     = "0.0.0.0/0"
}

variable "ingress_nlb_name" {
  type        = string
  description = "Ingress NLB name."
  default     = "talos-ingress"
}

variable "ingress_public_ipblock_size" {
  type        = number
  description = "Reserved public IP count for the ingress NLB."
  default     = 1
}

variable "ingress_http_target_port" {
  type        = number
  description = "Worker target port for HTTP ingress."
  default     = 30080
}

variable "ingress_https_target_port" {
  type        = number
  description = "Worker target port for HTTPS ingress."
  default     = 30443
}

variable "ingress_target_proxy_protocol" {
  type        = string
  description = "Proxy Protocol version used on ingress NLB targets."
  default     = "v2"
}

variable "ssh_public_key_paths" {
  type        = list(string)
  description = "Public SSH keys injected into Ubuntu bootstrap images."
  default     = []
}

variable "cpu_family" {
  type        = string
  description = "CPU family for all VMs."
  default     = "INTEL_SKYLAKE"
}

variable "default_volume_type" {
  type        = string
  description = "Default boot volume disk type."
  default     = "SSD Standard"
}

variable "bootstrap_commands" {
  type        = list(string)
  description = "Commands executed on Ubuntu bootstrap nodes during first boot."
  default = [
    "apt update",
    "apt install -y curl wget kexec-tools",
  ]
}

variable "talosctl_version" {
  type        = string
  description = "Talosctl version installed on the bastion."
  default     = "v1.13.3"
}

variable "ssh_port" {
  type        = number
  description = "SSH port for Ubuntu bootstrap hosts."
  default     = 2222
}

variable "worker_boot_mode" {
  type        = string
  description = "Worker provisioning mode: ubuntu_bootstrap, talos_private_image, talos_nocloud_private_image."
  default     = "ubuntu_bootstrap"

  validation {
    condition     = contains(["ubuntu_bootstrap", "talos_private_image", "talos_nocloud_private_image"], var.worker_boot_mode)
    error_message = "worker_boot_mode must be one of: ubuntu_bootstrap, talos_private_image, talos_nocloud_private_image."
  }
}

variable "worker_private_image_name" {
  type        = string
  description = "IONOS private image name used for Talos worker boot modes."
  default     = null
}

variable "worker_generated_config_dir" {
  type        = string
  description = "Directory with rendered Talos worker machine configs."
  default     = ".generated/talos-configs"
}

variable "create_worker_storage_disks" {
  type        = bool
  description = "Attach dedicated additional worker disks."
  default     = true
}

variable "worker_storage_disk_size" {
  type        = number
  description = "Size in GiB of additional worker disks."
  default     = 40
}

variable "worker_storage_disk_type" {
  type        = string
  description = "Disk type used for worker storage disks."
  default     = "SSD Standard"
}

variable "worker_storage_disk_bus" {
  type        = string
  description = "Bus type used for worker storage disks."
  default     = "VIRTIO"
}

variable "bastion_server" {
  type = object({
    name        = string
    ip          = string
    private_mac = string
    cpu_cores   = number
    memory      = number
    volume_size = number
  })
  description = "Bastion server configuration."
  default = {
    name        = "bastion"
    ip          = "10.10.0.5"
    private_mac = "02:01:10:10:00:05"
    cpu_cores   = 1
    memory      = 2048
    volume_size = 40
  }
}

variable "control_plane_server" {
  type = object({
    name        = string
    ip          = string
    cpu_cores   = number
    memory      = number
    volume_size = number
  })
  description = "Single control plane server configuration."
  default = {
    name        = "cp-1"
    ip          = "10.10.0.10"
    cpu_cores   = 2
    memory      = 4096
    volume_size = 80
  }
}

variable "worker_servers" {
  type = list(object({
    name        = string
    ip          = string
    mac         = string
    pxe_mac     = optional(string)
    cpu_cores   = number
    memory      = number
    volume_size = number
  }))
  description = "Talos worker server inventory."
  default = [
    {
      name        = "worker-1"
      ip          = "10.10.0.21"
      mac         = "02:01:10:10:00:21"
      pxe_mac     = "02:01:10:20:00:21"
      cpu_cores   = 2
      memory      = 4096
      volume_size = 80
    },
    {
      name        = "worker-2"
      ip          = "10.10.0.22"
      mac         = "02:01:10:10:00:22"
      pxe_mac     = "02:01:10:20:00:22"
      cpu_cores   = 2
      memory      = 4096
      volume_size = 80
    },
    {
      name        = "worker-3"
      ip          = "10.10.0.23"
      mac         = "02:01:10:10:00:23"
      pxe_mac     = "02:01:10:20:00:23"
      cpu_cores   = 2
      memory      = 4096
      volume_size = 80
    },
  ]
}
