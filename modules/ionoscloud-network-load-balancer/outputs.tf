output "id" {
  description = "NLB ID."
  value       = var.enabled ? ionoscloud_networkloadbalancer.this[0].id : null
}

output "public_ips" {
  description = "Public IPs exposed by the NLB."
  value       = var.enabled ? local.effective_public_ips : []
}
