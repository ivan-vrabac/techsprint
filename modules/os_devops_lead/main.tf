terraform {
  required_providers {
    openstack = {
      source  = "terraform-provider-openstack/openstack"
      version = "~> 1.54"
    }
  }
}

data "openstack_identity_role_v3" "admin" {
  name = "admin"
}

# Keystone projekt za lead
resource "openstack_identity_project_v3" "lead" {
  name        = "project-techsprint-lead"
  description = "TechSprint devops lead project"
}

# Keystone korisnik - devops lead (ana.anic)
resource "openstack_identity_user_v3" "lead" {
  name               = "ana.anic"
  default_project_id = openstack_identity_project_v3.lead.id
  password           = var.lead_password

  ignore_change_password_upon_first_use = true
}

# Lead dobiva admin role na svim dev projektima
resource "openstack_identity_role_assignment_v3" "lead_on_dev" {
  for_each = var.developer_project_ids

  user_id    = openstack_identity_user_v3.lead.id
  project_id = each.value
  role_id    = data.openstack_identity_role_v3.admin.id
}

# Lead admin na svom projektu
resource "openstack_identity_role_assignment_v3" "lead_on_own" {
  user_id    = openstack_identity_user_v3.lead.id
  project_id = openstack_identity_project_v3.lead.id
  role_id    = data.openstack_identity_role_v3.admin.id
}

# Security group - SSH samo iz jumphost mreže
resource "openstack_networking_secgroup_v2" "lead" {
  name        = "sg-techsprint-lead"
  description = "Lead VM - SSH samo iz jumphost mreže"
  tags        = values(var.tags)
}

resource "openstack_networking_secgroup_rule_v2" "ssh" {
  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = "tcp"
  port_range_min    = 22
  port_range_max    = 22
  remote_ip_prefix  = "10.0.0.0/24"
  security_group_id = openstack_networking_secgroup_v2.lead.id
}

# Lead VM u jumphost mreži
resource "openstack_compute_instance_v2" "lead" {
  name            = "vm-techsprint-lead"
  flavor_name     = var.flavor_small
  key_pair        = var.keypair_name
  security_groups = [openstack_networking_secgroup_v2.lead.name]
  tags            = values(var.tags)

  image_name = var.image_name

  network {
    uuid        = var.jumphost_network_id
    fixed_ip_v4 = "10.0.0.5"
  }

  user_data = <<-EOF
    #cloud-config
    hostname: vm-techsprint-lead
    fqdn: vm-techsprint-lead.techsprint.local
    packages: [openssh-server]
    runcmd:
      - systemctl enable --now sshd
  EOF
}
