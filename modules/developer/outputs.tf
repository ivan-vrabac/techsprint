output "vnet_id" {
  value = azurerm_virtual_network.dev.id
}

output "resource_group_name" {
  value = azurerm_resource_group.dev.name
}

output "resource_group_id" {
  value = azurerm_resource_group.dev.id
}

output "moodle1_private_ip" {
  value = azurerm_network_interface.moodle1.private_ip_address
}

output "moodle2_private_ip" {
  value = var.enable_second_moodle ? azurerm_network_interface.moodle2[0].private_ip_address : null
}

output "lb_private_ip" {
  value = azurerm_lb.moodle.private_ip_address
}

output "identity_principal_id" {
  value = azurerm_user_assigned_identity.dev.principal_id
}