terraform {
  required_providers {
    openstack = {
      source  = "terraform-provider-openstack/openstack"
      version = "~> 1.54"
    }
  }
}

locals {
  name     = "${var.ime}${var.prezime}"
  cidr     = "10.${var.index + 1}.0.0/24"
  fixed_ip = "10.${var.index + 1}.0.5"
}

# Keystone projekt
resource "openstack_identity_project_v3" "dev" {
  name        = "project-techsprint-dev-${local.name}"
  description = "TechSprint dev project - ${var.ime} ${var.prezime}"
}

# Keystone korisnik
resource "openstack_identity_user_v3" "dev" {
  name               = "${var.ime}.${var.prezime}"
  default_project_id = openstack_identity_project_v3.dev.id
  password           = var.dev_password

  ignore_change_password_upon_first_use = true
}

# Member role (preuzimamo postojeću)
data "openstack_identity_role_v3" "member" {
  name = "member"
}

resource "openstack_identity_role_assignment_v3" "dev" {
  user_id    = openstack_identity_user_v3.dev.id
  project_id = openstack_identity_project_v3.dev.id
  role_id    = data.openstack_identity_role_v3.member.id
}

# Security group - SSH/HTTP/HTTPS samo iz jumphost mreže
resource "openstack_networking_secgroup_v2" "dev" {
  name        = "sg-techsprint-dev-${local.name}"
  description = "Dev VM - pristup samo iz jumphost mreže"
  tags        = values(var.tags)
}

resource "openstack_networking_secgroup_rule_v2" "ssh" {
  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = "tcp"
  port_range_min    = 22
  port_range_max    = 22
  remote_ip_prefix  = "10.0.0.0/24"
  security_group_id = openstack_networking_secgroup_v2.dev.id
}

resource "openstack_networking_secgroup_rule_v2" "http" {
  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = "tcp"
  port_range_min    = 80
  port_range_max    = 80
  remote_ip_prefix  = "10.0.0.0/24"
  security_group_id = openstack_networking_secgroup_v2.dev.id
}

resource "openstack_networking_secgroup_rule_v2" "https" {
  direction         = "ingress"
  ethertype         = "IPv4"
  protocol          = "tcp"
  port_range_min    = 443
  port_range_max    = 443
  remote_ip_prefix  = "10.0.0.0/24"
  security_group_id = openstack_networking_secgroup_v2.dev.id
}

# Mreža
resource "openstack_networking_network_v2" "dev" {
  name           = "net-techsprint-${local.name}"
  admin_state_up = true
  tags           = values(var.tags)
}

resource "openstack_networking_subnet_v2" "dev" {
  name            = "snet-techsprint-${local.name}"
  network_id      = openstack_networking_network_v2.dev.id
  cidr            = local.cidr
  ip_version      = 4
  dns_nameservers = ["8.8.8.8", "1.1.1.1"]
  tags            = values(var.tags)
}

# Povežemo dev mrežu na glavni router (izolacija via SG, ne routing)
resource "openstack_networking_router_interface_v2" "dev" {
  router_id = var.router_id
  subnet_id = openstack_networking_subnet_v2.dev.id
}

# OS volume (30GB) + Data volume (64GB) = 2 diska po instanci
resource "openstack_blockstorage_volume_v3" "data" {
  name        = "datadisk-techsprint-${local.name}-moodle1"
  size        = 15
  description = "Data disk za ${var.ime} ${var.prezime} Moodle VM"
  metadata    = var.tags
}

data "openstack_images_image_v2" "rocky" {
  name        = var.image_name
  most_recent = true
}

# Moodle VM - 2vCPU / 4GB RAM
resource "openstack_compute_instance_v2" "moodle" {
  name            = "vm-techsprint-${local.name}-moodle1"
  flavor_name     = var.flavor_medium
  key_pair        = var.keypair_name
  security_groups = [openstack_networking_secgroup_v2.dev.name]
  tags            = values(var.tags)

  # Ephemeral OS disk iz flavora (40GB) - ne koristi Cinder pool
  image_name = var.image_name

  network {
    uuid        = openstack_networking_network_v2.dev.id
    fixed_ip_v4 = local.fixed_ip
  }

  user_data = <<-EOF
    #cloud-config
    hostname: vm-techsprint-${local.name}-moodle1
    fqdn: vm-techsprint-${local.name}-moodle1.techsprint.local
    packages: [rclone, nfs-utils]
    runcmd:
      - mkfs.xfs /dev/vdb
      - mkdir -p /data
      - echo '/dev/vdb /data xfs defaults 0 0' >> /etc/fstab
      - mount -a
      - mkdir -p /root/.config/rclone
      - |
        cat > /root/.config/rclone/rclone.conf << 'RCLONE'
        [swift]
        type = swift
        env_auth = false
        auth = ${var.os_auth_url}
        user = ${var.ime}.${var.prezime}
        key = ${var.dev_password}
        tenant = project-techsprint-dev-${local.name}
        RCLONE
      - mkdir -p /mnt/swift
      - rclone mount swift:container-techsprint-${local.name}-moodle /mnt/swift --daemon || true
  EOF

  depends_on = [openstack_networking_router_interface_v2.dev]
}

# Prikači data disk
resource "openstack_compute_volume_attach_v2" "data" {
  instance_id = openstack_compute_instance_v2.moodle.id
  volume_id   = openstack_blockstorage_volume_v3.data.id
}

# Swift container
resource "openstack_objectstorage_container_v1" "moodle" {
  name          = "container-techsprint-${local.name}-moodle"
  force_destroy = true
  metadata      = var.tags
}
