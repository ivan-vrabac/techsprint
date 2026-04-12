terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.0"
    }
  }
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
  enable_second_moodle = each.key == "lukalukic" ? true : false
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