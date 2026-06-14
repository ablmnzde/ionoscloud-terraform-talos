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

  dynamic "nic" {
    for_each = var.create_private_nic ? [1] : []

    content {
      name            = "${var.name}-private"
      lan             = var.private_lan_id
      dhcp            = false
      ips             = var.private_ips
      firewall_active = false
    }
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
