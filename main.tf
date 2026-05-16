terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.0"
    }
    openstack = {
      source  = "terraform-provider-openstack/openstack"
      version = "~> 1.54"
    }
  }
}

provider "openstack" {
  auth_url    = var.os_auth_url
  user_name   = var.os_username
  password    = var.os_password
  tenant_name = var.os_tenant_name
  domain_name = var.os_domain_name
  region      = var.os_region
}

provider "azurerm" {
  features {}
  subscription_id = var.subscription_id
}

module "jumphost" {
  source         = "./modules/jumphost"
  location       = var.location
  tags           = var.project_tags
  admin_password = var.admin_password
}

output "jumphost_public_ip" {
  value = module.jumphost.jumphost_public_ip
}

locals {
  developers = [for u in var.users : u if u.rola == "developer"]

  # Svaki developer dobiva svoj CIDR blok
  dev_vnets = {
    for i, dev in local.developers :
    "${dev.ime}${dev.prezime}" => {
      vnet_cidr   = "10.${i + 1}.0.0/24"
      subnet_cidr = "10.${i + 1}.0.0/26"
    }
  }
}

module "developer" {
  for_each = { for dev in local.developers : "${dev.ime}${dev.prezime}" => dev }

  source         = "./modules/developer"
  location       = var.location
  tags           = var.project_tags
  admin_password = var.admin_password

  ime     = each.value.ime
  prezime = each.value.prezime

  vnet_cidr   = local.dev_vnets["${each.value.ime}${each.value.prezime}"].vnet_cidr
  subnet_cidr = local.dev_vnets["${each.value.ime}${each.value.prezime}"].subnet_cidr

  jumphost_vnet_id             = module.jumphost.jumphost_vnet_id
  jumphost_vnet_name           = module.jumphost.jumphost_vnet_name
  jumphost_resource_group_name = module.jumphost.jumphost_resource_group_name
  enable_second_moodle = false
}

module "devops_lead" {
  source         = "./modules/devops_lead"
  location       = var.location
  tags           = var.project_tags
  admin_password = var.admin_password

  subscription_id    = var.subscription_id
  jumphost_subnet_id = module.jumphost.jumphost_subnet_id

  developer_resource_group_ids = {
    for key, dev in module.developer : key => dev.resource_group_id
  }
}

output "lead_vm_private_ip" {
  value = module.devops_lead.lead_vm_private_ip
}

output "jumphost_ip" {
  value = module.jumphost.jumphost_public_ip
}

output "developer_lb_ips" {
  value = {
    for key, dev in module.developer : key => dev.lb_private_ip
  }
}

# ── OpenStack ──────────────────────────────────────────────

data "openstack_networking_network_v2" "external" {
  name     = var.os_external_network
  external = true
}

module "os_jumphost" {
  source = "./modules/os_jumphost"
  count  = var.deploy_openstack ? 1 : 0

  external_network_id   = data.openstack_networking_network_v2.external.id
  external_network_name = var.os_external_network
  ssh_public_key        = var.os_ssh_public_key
  tags                  = var.project_tags
}

locals {
  os_developers = [for u in var.users : u if u.rola == "developer"]
}

module "os_developer" {
  for_each = var.deploy_openstack ? {
    for i, dev in local.os_developers :
    "${dev.ime}${dev.prezime}" => merge(dev, { index = i })
  } : {}

  source = "./modules/os_developer"

  ime                 = each.value.ime
  prezime             = each.value.prezime
  index               = each.value.index
  jumphost_network_id = module.os_jumphost[0].network_id
  router_id           = module.os_jumphost[0].router_id
  external_network_id = data.openstack_networking_network_v2.external.id
  keypair_name        = module.os_jumphost[0].keypair_name
  os_auth_url         = var.os_auth_url
  tags                = var.project_tags
}

module "os_devops_lead" {
  source = "./modules/os_devops_lead"
  count  = var.deploy_openstack ? 1 : 0

  jumphost_network_id = module.os_jumphost[0].network_id
  keypair_name        = module.os_jumphost[0].keypair_name
  tags                = var.project_tags

  developer_project_ids = {
    for key, dev in module.os_developer : key => dev.project_id
  }
}

output "os_jumphost_floating_ip" {
  value = var.deploy_openstack ? module.os_jumphost[0].floating_ip : null
}

output "os_lead_ip" {
  value = var.deploy_openstack ? module.os_devops_lead[0].vm_ip : null
}

output "os_developer_vms" {
  value = var.deploy_openstack ? {
    for key, dev in module.os_developer : key => {
      ip             = dev.vm_ip
      swift_container = dev.swift_container
    }
  } : null
}