terraform {
  required_providers {
    openstack = {
      source  = "terraform-provider-openstack/openstack"
      version = "~> 1.54"
    }
  }
}

resource "openstack_identity_project_v3" "jumphost" {
  name        = "project-techsprint-jumphost"
  description = "TechSprint jumphost project"
}

resource "openstack_networking_secgroup_v2" "jumphost" {
  name        = "sg-techsprint-jumphost"
  description = "Inbound SSH from anywhere, ICMP"
  tags        = values(var.tags)
}

resource "openstack_networking_secgroup_rule_v2" "ssh" {
  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = "tcp"
  port_range_min    = 22
  port_range_max    = 22
  remote_ip_prefix  = "0.0.0.0/0"
  security_group_id = openstack_networking_secgroup_v2.jumphost.id
}

resource "openstack_networking_secgroup_rule_v2" "icmp" {
  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = "icmp"
  remote_ip_prefix  = "0.0.0.0/0"
  security_group_id = openstack_networking_secgroup_v2.jumphost.id
}

resource "openstack_networking_network_v2" "jumphost" {
  name           = "net-techsprint-jumphost"
  admin_state_up = true
  tags           = values(var.tags)
}

resource "openstack_networking_subnet_v2" "jumphost" {
  name            = "snet-techsprint-jumphost"
  network_id      = openstack_networking_network_v2.jumphost.id
  cidr            = "10.0.0.0/24"
  ip_version      = 4
  dns_nameservers = ["8.8.8.8", "1.1.1.1"]
  tags            = values(var.tags)
}

resource "openstack_networking_router_v2" "main" {
  name                = "router-techsprint"
  admin_state_up      = true
  external_network_id = var.external_network_id
  tags                = values(var.tags)
}

resource "openstack_networking_router_interface_v2" "jumphost" {
  router_id = openstack_networking_router_v2.main.id
  subnet_id = openstack_networking_subnet_v2.jumphost.id
}

resource "openstack_compute_keypair_v2" "techsprint" {
  name       = "key-techsprint"
  public_key = var.ssh_public_key
}

resource "openstack_compute_instance_v2" "jumphost" {
  name            = "vm-techsprint-jumphost"
  flavor_name     = var.flavor_small
  key_pair        = openstack_compute_keypair_v2.techsprint.name
  security_groups = [openstack_networking_secgroup_v2.jumphost.name]
  tags            = values(var.tags)

  image_name = var.image_name

  network {
    uuid        = openstack_networking_network_v2.jumphost.id
    fixed_ip_v4 = "10.0.0.4"
  }

  user_data = <<-EOF
    #cloud-config
    hostname: vm-techsprint-jumphost
    fqdn: vm-techsprint-jumphost.techsprint.local
    packages: [openssh-server]
    runcmd:
      - systemctl enable --now sshd
  EOF

  depends_on = [openstack_networking_router_interface_v2.jumphost]
}

resource "openstack_networking_floatingip_v2" "jumphost" {
  pool = var.external_network_name
}

resource "openstack_networking_floatingip_associate_v2" "jumphost" {
  floating_ip = openstack_networking_floatingip_v2.jumphost.address
  port_id     = openstack_compute_instance_v2.jumphost.network[0].port
}
