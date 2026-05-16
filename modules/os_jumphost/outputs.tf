output "floating_ip" {
  value = openstack_networking_floatingip_v2.jumphost.address
}

output "network_id" {
  value = openstack_networking_network_v2.jumphost.id
}

output "subnet_id" {
  value = openstack_networking_subnet_v2.jumphost.id
}

output "router_id" {
  value = openstack_networking_router_v2.main.id
}

output "secgroup_name" {
  value = openstack_networking_secgroup_v2.jumphost.name
}

output "keypair_name" {
  value = openstack_compute_keypair_v2.techsprint.name
}
