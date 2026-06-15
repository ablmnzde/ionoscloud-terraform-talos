resource "ionoscloud_ipblock" "this" {
  count = var.enabled ? 1 : 0

  location = var.location
  size     = var.public_ipblock_size
  name     = var.public_ipblock_name
}

resource "ionoscloud_natgateway" "this" {
  count = var.enabled ? 1 : 0

  datacenter_id = var.datacenter_id
  name          = var.name
  public_ips    = [ionoscloud_ipblock.this[0].ips[0]]

  lans {
    id          = var.private_lan_id
    gateway_ips = ["${var.private_gateway_ip}/${split("/", var.private_lan_cidr)[1]}"]
  }
}

resource "ionoscloud_natgateway_rule" "snat_any" {
  count = var.enabled ? 1 : 0

  datacenter_id = var.datacenter_id
  natgateway_id = ionoscloud_natgateway.this[0].id
  name          = "snat-any"
  type          = "SNAT"
  protocol      = "ALL"
  source_subnet = var.private_lan_cidr
  public_ip     = ionoscloud_ipblock.this[0].ips[0]
  target_subnet = var.target_subnet
}
