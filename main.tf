resource "ionoscloud_datacenter" "talos" {
  name     = var.dc_name
  location = var.dc_location
}

resource "ionoscloud_lan" "public" {
  name          = var.public_lan_name
  datacenter_id = ionoscloud_datacenter.talos.id
  public        = true
}

resource "ionoscloud_lan" "private" {
  name          = var.private_lan_name
  datacenter_id = ionoscloud_datacenter.talos.id
  public        = false
}

resource "ionoscloud_lan" "pxe" {
  count = var.create_pxe_lan ? 1 : 0

  name          = var.pxe_lan_name
  datacenter_id = ionoscloud_datacenter.talos.id
  public        = false
}

resource "random_password" "server_password" {
  length  = 16
  special = false
  upper   = true
  lower   = true
  numeric = true
}

resource "terraform_data" "bastion_cloud_init" {
  input = local.bastion_user_data
}

resource "terraform_data" "control_plane_cloud_init" {
  input = local.control_plane_user_data
}

resource "terraform_data" "worker_cloud_init" {
  for_each = local.worker_user_data_by_name

  input = each.value
}

module "bastion" {
  source = "./modules/ionoscloud-bastion"

  name           = var.bastion_server.name
  datacenter_id  = ionoscloud_datacenter.talos.id
  public_lan_id  = ionoscloud_lan.public.id
  private_lan_id = ionoscloud_lan.private.id
  pxe_lan_id     = var.create_pxe_lan ? ionoscloud_lan.pxe[0].id : null
  private_ip     = var.bastion_server.ip
  private_mac    = var.bastion_server.private_mac
  pxe_ip         = var.pxe_bastion_ip
  pxe_mac        = var.pxe_bastion_mac
  create_pxe_nic = var.create_pxe_lan
  cores          = var.bastion_server.cpu_cores
  ram            = var.bastion_server.memory
  cpu_family     = var.cpu_family
  image_name     = data.ionoscloud_image.ubuntu_24_04.name
  image_password = random_password.server_password.result
  ssh_keys       = local.ssh_public_key_paths
  volume_size    = var.bastion_server.volume_size
  disk_type      = var.default_volume_type
  user_data      = local.bastion_user_data
}

module "nat_gateway" {
  source = "./modules/ionoscloud-nat-gateway"

  enabled             = var.create_nat_gateway
  datacenter_id       = ionoscloud_datacenter.talos.id
  location            = var.dc_location
  name                = var.nat_gateway_name
  public_ipblock_name = local.nat_gateway_ipblock_name
  public_ipblock_size = var.nat_gateway_ipblock_size
  private_lan_id      = ionoscloud_lan.private.id
  private_gateway_ip  = var.nat_gateway_private_ip
  private_lan_cidr    = var.private_lan_cidr
  target_subnet       = var.nat_gateway_target_subnet
}

module "control_plane" {
  source = "./modules/ionoscloud-talos-node"

  name           = var.control_plane_server.name
  datacenter_id  = ionoscloud_datacenter.talos.id
  cores          = var.control_plane_server.cpu_cores
  ram            = var.control_plane_server.memory
  cpu_family     = var.cpu_family
  image_name     = data.ionoscloud_image.ubuntu_24_04.name
  image_password = random_password.server_password.result
  ssh_keys       = local.ssh_public_key_paths
  volume_size    = var.control_plane_server.volume_size
  disk_type      = var.default_volume_type
  user_data      = local.control_plane_user_data
  private_lan_id = ionoscloud_lan.private.id
  private_ips    = [var.control_plane_server.ip]
}

module "workers" {
  source   = "./modules/ionoscloud-talos-node"
  for_each = local.worker_servers_by_name

  name               = each.value.name
  datacenter_id      = ionoscloud_datacenter.talos.id
  cores              = each.value.cpu_cores
  ram                = each.value.memory
  cpu_family         = var.cpu_family
  image_name         = local.worker_image_name
  image_password     = local.workers_use_ubuntu_bootstrap ? random_password.server_password.result : null
  ssh_keys           = local.workers_use_ubuntu_bootstrap ? local.ssh_public_key_paths : null
  volume_size        = each.value.volume_size
  disk_type          = var.default_volume_type
  user_data          = local.worker_boot_volume_user_data_by_name_effective[each.key]
  private_lan_id     = ionoscloud_lan.private.id
  private_ips        = [each.value.ip]
  create_private_nic = !contains(local.pxe_boot_only_worker_names, each.key)
}

resource "terraform_data" "workers_preconditions" {
  input = var.worker_private_image_name

  lifecycle {
    precondition {
      condition     = local.workers_use_ubuntu_bootstrap || try(length(trimspace(var.worker_private_image_name)) > 0, false)
      error_message = "worker_private_image_name must be set when worker_boot_mode is talos_private_image or talos_nocloud_private_image."
    }
  }
}

resource "ionoscloud_volume" "worker_storage" {
  for_each = local.worker_storage_disks_by_name

  datacenter_id     = ionoscloud_datacenter.talos.id
  server_id         = module.workers[each.key].id
  name              = "${each.key}-storage"
  size              = each.value.size
  disk_type         = each.value.disk_type
  availability_zone = each.value.availability_zone
  licence_type      = each.value.licence_type
  bus               = each.value.bus
}

resource "ionoscloud_nic" "worker_pxe" {
  for_each = local.pxe_worker_servers_by_name

  datacenter_id   = ionoscloud_datacenter.talos.id
  server_id       = module.workers[each.key].id
  lan             = ionoscloud_lan.pxe[0].id
  name            = "${each.value.name}-pxe"
  mac             = try(each.value.pxe_mac, null)
  dhcp            = true
  firewall_active = false
}

module "k8s_api_nlb" {
  source = "./modules/ionoscloud-network-load-balancer"

  enabled               = var.create_k8s_api_nlb
  datacenter_id         = ionoscloud_datacenter.talos.id
  location              = var.dc_location
  name                  = "${var.dc_name} Kubernetes API"
  listener_lan_id       = ionoscloud_lan.public.id
  target_lan_id         = ionoscloud_lan.private.id
  create_public_ipblock = local.create_public_ipblock
  public_ipblock_name   = local.public_ipblock_name
  public_ipblock_size   = var.public_ipblock_size
  private_ips           = [local.k8s_api_nlb_private_ip]
  forwarding_rules = [{
    name          = "kubernetes-api"
    algorithm     = "ROUND_ROBIN"
    protocol      = "TCP"
    listener_ip   = local.k8s_api_nlb_public_ip
    listener_port = 6443
    targets = [{
      ip   = var.control_plane_server.ip
      port = 6443
    }]
  }]
}

module "ingress_nlb" {
  source = "./modules/ionoscloud-network-load-balancer"

  enabled               = var.create_ingress_nlb
  datacenter_id         = ionoscloud_datacenter.talos.id
  location              = var.dc_location
  name                  = var.ingress_nlb_name
  listener_lan_id       = ionoscloud_lan.public.id
  target_lan_id         = ionoscloud_lan.private.id
  create_public_ipblock = var.create_ingress_nlb
  public_ipblock_name   = local.ingress_ipblock_name
  public_ipblock_size   = var.ingress_public_ipblock_size
  private_ips           = [local.ingress_nlb_private_ip]
  forwarding_rules = [
    {
      name          = "ingress-http"
      algorithm     = "ROUND_ROBIN"
      protocol      = "TCP"
      listener_ip   = local.ingress_nlb_public_ip
      listener_port = 80
      targets = [
        for ip in local.ingress_nlb_target_ips : {
          ip   = ip
          port = var.ingress_http_target_port
        }
      ]
    },
    {
      name          = "ingress-https"
      algorithm     = "ROUND_ROBIN"
      protocol      = "TCP"
      listener_ip   = local.ingress_nlb_public_ip
      listener_port = 443
      targets = [
        for ip in local.ingress_nlb_target_ips : {
          ip   = ip
          port = var.ingress_https_target_port
        }
      ]
    }
  ]
}
