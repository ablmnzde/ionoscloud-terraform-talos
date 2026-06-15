resource "ionoscloud_server" "this" {
  name              = var.name
  hostname          = var.name
  datacenter_id     = var.datacenter_id
  cores             = var.cores
  ram               = var.ram
  availability_zone = "AUTO"
  cpu_family        = var.cpu_family
  image_name        = var.image_name
  image_password    = var.image_password
  ssh_keys          = var.ssh_keys

  volume {
    name      = "${var.name}-boot"
    size      = var.volume_size
    disk_type = var.disk_type
    user_data = var.user_data
  }

  nic {
    name            = "${var.name}-public"
    lan             = var.public_lan_id
    dhcp            = var.public_ip_dhcp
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

resource "ionoscloud_nic" "private" {
  datacenter_id   = var.datacenter_id
  server_id       = ionoscloud_server.this.id
  lan             = var.private_lan_id
  name            = "${var.name}-private"
  mac             = var.private_mac
  dhcp            = false
  ips             = [var.private_ip]
  firewall_active = false
}

resource "ionoscloud_nic" "pxe" {
  count = var.create_pxe_nic ? 1 : 0

  datacenter_id   = var.datacenter_id
  server_id       = ionoscloud_server.this.id
  lan             = var.pxe_lan_id
  name            = "${var.name}-pxe"
  mac             = var.pxe_mac
  dhcp            = false
  ips             = [var.pxe_ip]
  firewall_active = false
}
