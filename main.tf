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

resource "ionoscloud_ipblock" "talos_public" {
  count = local.create_public_ipblock ? 1 : 0

  location = var.dc_location
  size     = var.public_ipblock_size
  name     = local.public_ipblock_name
}

resource "ionoscloud_ipblock" "talos_natgateway_public" {
  count = var.create_nat_gateway ? 1 : 0

  location = var.dc_location
  size     = var.nat_gateway_ipblock_size
  name     = local.nat_gateway_ipblock_name
}

resource "ionoscloud_ipblock" "talos_ingress_public" {
  count = var.create_ingress_nlb ? 1 : 0

  location = var.dc_location
  size     = var.ingress_public_ipblock_size
  name     = local.ingress_ipblock_name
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

resource "ionoscloud_server" "bastion" {
  name              = var.bastion_server.name
  hostname          = var.bastion_server.name
  datacenter_id     = ionoscloud_datacenter.talos.id
  cores             = var.bastion_server.cpu_cores
  ram               = var.bastion_server.memory
  availability_zone = "AUTO"
  cpu_family        = var.cpu_family
  image_name        = data.ionoscloud_image.ubuntu_24_04.name
  image_password    = random_password.server_password.result
  ssh_keys          = local.ssh_public_key_paths

  volume {
    name      = "${var.bastion_server.name}-boot"
    size      = var.bastion_server.volume_size
    disk_type = var.default_volume_type
    user_data = local.bastion_user_data
  }

  nic {
    name            = "${var.bastion_server.name}-public"
    lan             = ionoscloud_lan.public.id
    dhcp            = true
    firewall_active = false
  }

  lifecycle {
    ignore_changes = [
      image_name,
      image_password,
      volume.0.user_data,
      ssh_keys,
      cpu_family,
    ]
  }
}

resource "ionoscloud_nic" "bastion_private" {
  datacenter_id   = ionoscloud_datacenter.talos.id
  server_id       = ionoscloud_server.bastion.id
  lan             = ionoscloud_lan.private.id
  name            = "${var.bastion_server.name}-private"
  mac             = var.bastion_server.private_mac
  dhcp            = false
  ips             = [var.bastion_server.ip]
  firewall_active = false
}

resource "ionoscloud_nic" "bastion_pxe" {
  count = var.create_pxe_lan ? 1 : 0

  datacenter_id   = ionoscloud_datacenter.talos.id
  server_id       = ionoscloud_server.bastion.id
  lan             = ionoscloud_lan.pxe[0].id
  name            = "${var.bastion_server.name}-pxe"
  mac             = var.pxe_bastion_mac
  dhcp            = false
  ips             = [var.pxe_bastion_ip]
  firewall_active = false
}

resource "ionoscloud_natgateway" "talos" {
  count = var.create_nat_gateway ? 1 : 0

  datacenter_id = ionoscloud_datacenter.talos.id
  name          = var.nat_gateway_name
  public_ips    = [ionoscloud_ipblock.talos_natgateway_public[0].ips[0]]

  lans {
    id          = ionoscloud_lan.private.id
    gateway_ips = ["${var.nat_gateway_private_ip}/${split("/", var.private_lan_cidr)[1]}"]
  }
}

resource "ionoscloud_natgateway_rule" "snat_any" {
  count = var.create_nat_gateway ? 1 : 0

  datacenter_id = ionoscloud_datacenter.talos.id
  natgateway_id = ionoscloud_natgateway.talos[0].id
  name          = "snat-any"
  type          = "SNAT"
  protocol      = "ALL"
  source_subnet = var.private_lan_cidr
  public_ip     = ionoscloud_ipblock.talos_natgateway_public[0].ips[0]
  target_subnet = var.nat_gateway_target_subnet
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

resource "ionoscloud_networkloadbalancer" "k8s_api" {
  count = var.create_k8s_api_nlb ? 1 : 0

  datacenter_id  = ionoscloud_datacenter.talos.id
  name           = "${var.dc_name} Kubernetes API"
  listener_lan   = ionoscloud_lan.public.id
  target_lan     = ionoscloud_lan.private.id
  ips            = local.k8s_api_nlb_public_ip == null ? null : [local.k8s_api_nlb_public_ip]
  lb_private_ips = [local.k8s_api_nlb_private_ip]
}

resource "ionoscloud_networkloadbalancer_forwardingrule" "k8s_api" {
  count = var.create_k8s_api_nlb ? 1 : 0

  datacenter_id          = ionoscloud_datacenter.talos.id
  networkloadbalancer_id = ionoscloud_networkloadbalancer.k8s_api[0].id
  name                   = "kubernetes-api"
  algorithm              = "ROUND_ROBIN"
  protocol               = "TCP"
  listener_ip            = local.k8s_api_nlb_public_ip
  listener_port          = 6443

  targets {
    ip     = var.control_plane_server.ip
    port   = 6443
    weight = 1

    health_check {
      check          = true
      check_interval = 2000
      maintenance    = false
    }
  }
}

resource "ionoscloud_networkloadbalancer" "ingress" {
  count = var.create_ingress_nlb ? 1 : 0

  datacenter_id  = ionoscloud_datacenter.talos.id
  name           = var.ingress_nlb_name
  listener_lan   = ionoscloud_lan.public.id
  target_lan     = ionoscloud_lan.private.id
  ips            = [local.ingress_nlb_public_ip]
  lb_private_ips = [local.ingress_nlb_private_ip]
}

resource "ionoscloud_networkloadbalancer_forwardingrule" "ingress_http" {
  count = var.create_ingress_nlb ? 1 : 0

  datacenter_id          = ionoscloud_datacenter.talos.id
  networkloadbalancer_id = ionoscloud_networkloadbalancer.ingress[0].id
  name                   = "ingress-http"
  algorithm              = "ROUND_ROBIN"
  protocol               = "TCP"
  listener_ip            = local.ingress_nlb_public_ip
  listener_port          = 80

  dynamic "targets" {
    for_each = local.ingress_nlb_target_ips

    content {
      ip     = targets.value
      port   = var.ingress_http_target_port
      weight = 1

      health_check {
        check          = true
        check_interval = 2000
        maintenance    = false
      }
    }
  }
}

resource "ionoscloud_networkloadbalancer_forwardingrule" "ingress_https" {
  count = var.create_ingress_nlb ? 1 : 0

  datacenter_id          = ionoscloud_datacenter.talos.id
  networkloadbalancer_id = ionoscloud_networkloadbalancer.ingress[0].id
  name                   = "ingress-https"
  algorithm              = "ROUND_ROBIN"
  protocol               = "TCP"
  listener_ip            = local.ingress_nlb_public_ip
  listener_port          = 443

  dynamic "targets" {
    for_each = local.ingress_nlb_target_ips

    content {
      ip     = targets.value
      port   = var.ingress_https_target_port
      weight = 1

      health_check {
        check          = true
        check_interval = 2000
        maintenance    = false
      }
    }
  }
}
