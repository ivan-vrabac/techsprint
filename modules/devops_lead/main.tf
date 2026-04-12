resource "azurerm_resource_group" "lead" {
  name     = "rg-techsprint-lead"
  location = var.location
  tags     = var.tags
}

# Lead VM ide u jumphost VNet - ima pristup svim mrezama
resource "azurerm_network_interface" "lead" {
  name                = "nic-techsprint-lead"
  location            = var.location
  resource_group_name = azurerm_resource_group.lead.name
  tags                = var.tags

  ip_configuration {
    name                          = "ipconfig-lead"
    subnet_id                     = var.jumphost_subnet_id
    private_ip_address_allocation = "Dynamic"
  }
}

resource "azurerm_network_security_group" "lead" {
  name                = "nsg-techsprint-lead"
  location            = var.location
  resource_group_name = azurerm_resource_group.lead.name
  tags                = var.tags

  security_rule {
    name                       = "allow-ssh-from-jumphost"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "22"
    source_address_prefix      = "10.0.0.0/24"
    destination_address_prefix = "*"
  }

  security_rule {
    name                       = "allow-outbound-internet"
    priority                   = 200
    direction                  = "Outbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "*"
    destination_address_prefix = "Internet"
  }

  security_rule {
    name                       = "deny-all-inbound"
    priority                   = 4096
    direction                  = "Inbound"
    access                     = "Deny"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }
}

resource "azurerm_network_interface_security_group_association" "lead" {
  network_interface_id      = azurerm_network_interface.lead.id
  network_security_group_id = azurerm_network_security_group.lead.id
}

resource "azurerm_linux_virtual_machine" "lead" {
  name                            = "vm-techsprint-lead"
  location                        = var.location
  resource_group_name             = azurerm_resource_group.lead.name
  size                            = "Standard_B2s_v2"
  admin_username                  = "azureuser"
  admin_password                  = var.admin_password
  disable_password_authentication = false
  network_interface_ids           = [azurerm_network_interface.lead.id]
  tags                            = var.tags

  os_disk {
    name                 = "osdisk-techsprint-lead"
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
    disk_size_gb         = 30
  }

  source_image_reference {
    publisher = "almalinux"
    offer     = "almalinux-x86_64"
    sku       = "8-gen2"
    version   = "latest"
  }
}

resource "azurerm_managed_disk" "lead_data" {
  name                 = "datadisk-techsprint-lead"
  location             = var.location
  resource_group_name  = azurerm_resource_group.lead.name
  storage_account_type = "Standard_LRS"
  create_option        = "Empty"
  disk_size_gb         = 64
  tags                 = var.tags
}

resource "azurerm_virtual_machine_data_disk_attachment" "lead_data" {
  managed_disk_id    = azurerm_managed_disk.lead_data.id
  virtual_machine_id = azurerm_linux_virtual_machine.lead.id
  lun                = 0
  caching            = "ReadWrite"
}

# Lead Managed Identity
resource "azurerm_user_assigned_identity" "lead" {
  name                = "id-techsprint-lead"
  resource_group_name = azurerm_resource_group.lead.name
  location            = var.location
  tags                = var.tags
}

# Lead dobiva Contributor na svim developer resource grupama
resource "azurerm_role_assignment" "lead_contributor" {
  for_each             = var.developer_resource_group_ids
  scope                = each.value
  role_definition_name = "Contributor"
  principal_id         = azurerm_user_assigned_identity.lead.principal_id
}

# Lead dobiva Virtual Machine Contributor na subscription razini
resource "azurerm_role_assignment" "lead_vm_contributor" {
  scope                = "/subscriptions/${var.subscription_id}"
  role_definition_name = "Virtual Machine Contributor"
  principal_id         = azurerm_user_assigned_identity.lead.principal_id
}