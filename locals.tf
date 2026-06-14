locals {
  public_ipblock_name             = "${var.dc_name} Public IP Block"
  nat_gateway_ipblock_name        = "${var.dc_name} NAT Gateway Public IP Block"
  ingress_ipblock_name            = "${var.dc_name} Ingress Public IP Block"
  workers_use_ubuntu_bootstrap    = var.worker_boot_mode == "ubuntu_bootstrap"
  workers_use_talos_nocloud       = var.worker_boot_mode == "talos_nocloud_private_image"
  worker_image_name               = local.workers_use_ubuntu_bootstrap ? data.ionoscloud_image.ubuntu_24_04.name : var.worker_private_image_name
  worker_generated_config_dir_abs = startswith(var.worker_generated_config_dir, "/") ? var.worker_generated_config_dir : "${path.module}/${var.worker_generated_config_dir}"
  ssh_public_key_paths            = var.ssh_public_key_paths

  bastion_bootstrap_commands = concat(var.bootstrap_commands, [
    "curl -Lo /usr/local/bin/talosctl https://github.com/siderolabs/talos/releases/download/${var.talosctl_version}/talosctl-linux-amd64",
    "chmod +x /usr/local/bin/talosctl",
  ])

  bastion_user_data = base64encode(templatefile("${path.module}/cloud-init.yaml.tftpl", {
    fqdn              = var.bastion_server.name
    ssh_port          = var.ssh_port
    private_iface     = "ens7"
    private_mac       = var.bastion_server.private_mac
    private_ip_cidr   = "${var.bastion_server.ip}/${split("/", var.private_lan_cidr)[1]}"
    gateway_ip        = null
    nameservers       = []
    public_iface      = "ens6"
    public_mac        = null
    configure_public  = false
    manage_network    = false
    cloud_init_runcmd = local.bastion_bootstrap_commands
  }))

  control_plane_user_data = base64encode(templatefile("${path.module}/cloud-init.yaml.tftpl", {
    fqdn              = var.control_plane_server.name
    ssh_port          = var.ssh_port
    private_iface     = "ens6"
    private_mac       = null
    private_ip_cidr   = "${var.control_plane_server.ip}/${split("/", var.private_lan_cidr)[1]}"
    gateway_ip        = var.create_nat_gateway ? var.nat_gateway_private_ip : null
    nameservers       = var.create_nat_gateway ? ["1.1.1.1", "8.8.8.8"] : []
    public_iface      = "ens7"
    public_mac        = null
    configure_public  = false
    manage_network    = true
    cloud_init_runcmd = var.bootstrap_commands
  }))

  worker_servers_by_name = {
    for server in var.worker_servers : server.name => server
  }

  pxe_worker_servers_by_name = var.create_pxe_lan ? {
    for server in var.worker_servers : server.name => server if contains(var.pxe_worker_names, server.name)
  } : {}

  pxe_boot_only_worker_names = toset(var.pxe_boot_only_worker_names)

  worker_user_data_by_name = {
    for server in var.worker_servers :
    server.name => base64encode(templatefile("${path.module}/cloud-init.yaml.tftpl", {
      fqdn              = server.name
      ssh_port          = var.ssh_port
      private_iface     = "ens6"
      private_mac       = null
      private_ip_cidr   = "${server.ip}/${split("/", var.private_lan_cidr)[1]}"
      gateway_ip        = var.create_nat_gateway ? var.nat_gateway_private_ip : null
      nameservers       = var.create_nat_gateway ? ["1.1.1.1", "8.8.8.8"] : []
      public_iface      = "ens7"
      public_mac        = null
      configure_public  = false
      manage_network    = true
      cloud_init_runcmd = var.bootstrap_commands
    }))
  }

  worker_boot_volume_user_data_by_name = local.workers_use_ubuntu_bootstrap ? local.worker_user_data_by_name : {
    for server in var.worker_servers : server.name => null
  }

  worker_nocloud_user_data_by_name = local.workers_use_talos_nocloud ? {
    for server in var.worker_servers : server.name => try(filebase64("${local.worker_generated_config_dir_abs}/${server.name}.yaml"), null)
  } : {}

  worker_boot_volume_user_data_by_name_effective = local.workers_use_talos_nocloud ? local.worker_nocloud_user_data_by_name : local.worker_boot_volume_user_data_by_name

  create_public_ipblock = var.create_public_ipblock || var.create_k8s_api_nlb

  k8s_api_nlb_private_ip = "${cidrhost(var.private_lan_cidr, 100)}/24"
  k8s_api_nlb_public_ip  = local.create_public_ipblock ? ionoscloud_ipblock.talos_public[0].ips[0] : null
  ingress_nlb_private_ip = "${cidrhost(var.private_lan_cidr, 101)}/24"
  ingress_nlb_target_ips = [for server in var.worker_servers : server.ip]
  ingress_nlb_public_ip  = var.create_ingress_nlb ? ionoscloud_ipblock.talos_ingress_public[0].ips[0] : null

  worker_storage_disks_by_name = var.create_worker_storage_disks ? {
    for server in var.worker_servers : server.name => {
      size              = var.worker_storage_disk_size
      disk_type         = var.worker_storage_disk_type
      bus               = var.worker_storage_disk_bus
      availability_zone = "AUTO"
      licence_type      = "UNKNOWN"
    }
  } : {}
}
