resource "ionoscloud_ipblock" "this" {
  count = var.enabled && var.create_public_ipblock ? 1 : 0

  location = var.location
  size     = var.public_ipblock_size
  name     = var.public_ipblock_name
}

locals {
  effective_public_ips = var.create_public_ipblock ? ionoscloud_ipblock.this[0].ips : var.public_ips
}

resource "ionoscloud_networkloadbalancer" "this" {
  count = var.enabled ? 1 : 0

  datacenter_id  = var.datacenter_id
  name           = var.name
  listener_lan   = var.listener_lan_id
  target_lan     = var.target_lan_id
  ips            = length(local.effective_public_ips) == 0 ? null : local.effective_public_ips
  lb_private_ips = var.private_ips
}

resource "ionoscloud_networkloadbalancer_forwardingrule" "this" {
  count = var.enabled ? length(var.forwarding_rules) : 0

  datacenter_id          = var.datacenter_id
  networkloadbalancer_id = ionoscloud_networkloadbalancer.this[0].id
  name                   = var.forwarding_rules[count.index].name
  algorithm              = var.forwarding_rules[count.index].algorithm
  protocol               = var.forwarding_rules[count.index].protocol
  listener_ip            = var.forwarding_rules[count.index].listener_ip
  listener_port          = var.forwarding_rules[count.index].listener_port

  dynamic "targets" {
    for_each = var.forwarding_rules[count.index].targets

    content {
      ip     = targets.value.ip
      port   = targets.value.port
      weight = try(targets.value.weight, 1)

      health_check {
        check          = try(targets.value.check, true)
        check_interval = try(targets.value.check_interval, 2000)
        maintenance    = try(targets.value.maintenance, false)
      }
    }
  }
}
