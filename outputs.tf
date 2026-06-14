output "talos_datacenter_id" {
  description = "IONOS datacenter ID."
  value       = ionoscloud_datacenter.talos.id
}

output "private_lan_id" {
  description = "Private LAN ID used by Talos nodes."
  value       = ionoscloud_lan.private.id
}

output "bastion_public_ip" {
  description = "Public IPv4 assigned to the bastion public NIC."
  value       = try(one(ionoscloud_server.bastion.nic[0].ips), null)
}

output "bastion_private_ip" {
  description = "Private IPv4 assigned to the bastion private NIC."
  value       = var.bastion_server.ip
}

output "control_plane_private_ip" {
  description = "Private IPv4 of the Talos control plane node."
  value       = var.control_plane_server.ip
}

output "worker_private_ips" {
  description = "Private IPv4 addresses of Talos worker nodes."
  value = {
    for name, server in local.worker_servers_by_name : name => server.ip
  }
}

output "worker_storage_volume_ids" {
  description = "Additional worker storage volume IDs."
  value = {
    for name, volume in ionoscloud_volume.worker_storage : name => volume.id
  }
}

output "k8s_api_nlb_public_ip" {
  description = "Public IP used by the optional Kubernetes API NLB."
  value       = local.k8s_api_nlb_public_ip
}

output "nat_gateway_private_ip" {
  description = "Private IP exposed by the optional NAT gateway."
  value       = var.create_nat_gateway ? var.nat_gateway_private_ip : null
}

output "nat_gateway_public_ip" {
  description = "Public IP assigned to the optional NAT gateway."
  value       = var.create_nat_gateway ? ionoscloud_ipblock.talos_natgateway_public[0].ips[0] : null
}

output "ingress_nlb_public_ip" {
  description = "Public IP assigned to the optional ingress NLB."
  value       = local.ingress_nlb_public_ip
}

output "ingress_nlb_private_ip" {
  description = "Private IP assigned to the optional ingress NLB."
  value       = var.create_ingress_nlb ? local.ingress_nlb_private_ip : null
}

output "bootstrap_server_password" {
  description = "Initial Ubuntu password used on bootstrap hosts."
  value       = random_password.server_password.result
  sensitive   = true
}
