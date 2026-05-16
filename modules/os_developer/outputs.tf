output "vm_ip" {
  value = openstack_compute_instance_v2.moodle.access_ip_v4
}

output "vm_name" {
  value = openstack_compute_instance_v2.moodle.name
}

output "project_id" {
  value = openstack_identity_project_v3.dev.id
}

output "project_name" {
  value = openstack_identity_project_v3.dev.name
}

output "swift_container" {
  value = openstack_objectstorage_container_v1.moodle.name
}

output "network_id" {
  value = openstack_networking_network_v2.dev.id
}
