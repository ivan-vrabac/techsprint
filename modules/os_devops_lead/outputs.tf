output "vm_ip" {
  value = openstack_compute_instance_v2.lead.access_ip_v4
}

output "lead_user" {
  value = openstack_identity_user_v3.lead.name
}

output "project_id" {
  value = openstack_identity_project_v3.lead.id
}
