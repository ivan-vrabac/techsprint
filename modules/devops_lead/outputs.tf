output "lead_vm_private_ip" {
  value = azurerm_network_interface.lead.private_ip_address
}

output "lead_identity_principal_id" {
  value = azurerm_user_assigned_identity.lead.principal_id
}

output "lead_resource_group_name" {
  value = azurerm_resource_group.lead.name
}