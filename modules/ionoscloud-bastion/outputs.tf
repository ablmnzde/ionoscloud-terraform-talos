output "id" {
  description = "Bastion server ID."
  value       = ionoscloud_server.this.id
}

output "public_ip" {
  description = "Public IPv4 assigned to the bastion public NIC."
  value       = try(one(ionoscloud_server.this.nic[0].ips), null)
}

output "private_ip" {
  description = "Private IPv4 assigned to the bastion private NIC."
  value       = var.private_ip
}
