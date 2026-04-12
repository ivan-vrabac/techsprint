output "jumphost_public_ip" {
  description = "Javna IP adresa jumphost VM-a"
  value       = azurerm_public_ip.jumphost.ip_address
}

output "jumphost_vnet_id" {
  description = "VNet ID jumphost mreže"
  value       = azurerm_virtual_network.jumphost.id
}

output "jumphost_vnet_name" {
  description = "VNet naziv jumphost mreže"
  value       = azurerm_virtual_network.jumphost.name
}

output "jumphost_resource_group_name" {
  description = "Resource group jumphost-a"
  value       = azurerm_resource_group.jumphost.name
}