output "id" {
  description = "NAT gateway ID."
  value       = var.enabled ? ionoscloud_natgateway.this[0].id : null
}

output "public_ip" {
  description = "Public IP assigned to the NAT gateway."
  value       = var.enabled ? ionoscloud_ipblock.this[0].ips[0] : null
}

output "private_ip" {
  description = "Private IP exposed by the NAT gateway."
  value       = var.enabled ? var.private_gateway_ip : null
}
