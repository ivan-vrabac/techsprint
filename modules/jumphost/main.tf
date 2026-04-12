resource "azurerm_resource_group" "jumphost" {
  name     = "rg-techsprint-jumphost"
  location = var.location
  tags     = var.tags
}

resource "azurerm_virtual_network" "jumphost" {
  name                = "vnet-techsprint-jumphost"
  location            = var.location
  resource_group_name = azurerm_resource_group.jumphost.name
  address_space       = ["10.0.0.0/24"]
  tags                = var.tags
}

resource "azurerm_subnet" "jumphost" {
  name                 = "snet-techsprint-jumphost"
  resource_group_name  = azurerm_resource_group.jumphost.name
  virtual_network_name = azurerm_virtual_network.jumphost.name
  address_prefixes     = ["10.0.0.0/26"]
}

resource "azurerm_public_ip" "jumphost" {
  name                = "pip-techsprint-jumphost"
  location            = var.location
  resource_group_name = azurerm_resource_group.jumphost.name
  allocation_method   = "Static"
  sku                 = "Standard"
  tags                = var.tags
}

resource "azurerm_network_security_group" "jumphost" {
  name                = "nsg-techsprint-jumphost"
  location            = var.location
  resource_group_name = azurerm_resource_group.jumphost.name
  tags                = var.tags

  security_rule {
    name                       = "allow-ssh-inbound"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "22"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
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

resource "azurerm_network_interface" "jumphost" {
  name                = "nic-techsprint-jumphost"
  location            = var.location
  resource_group_name = azurerm_resource_group.jumphost.name
  tags                = var.tags

  ip_configuration {
    name                          = "ipconfig-jumphost"
    subnet_id                     = azurerm_subnet.jumphost.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.jumphost.id
  }
}

resource "azurerm_network_interface_security_group_association" "jumphost" {
  network_interface_id      = azurerm_network_interface.jumphost.id
  network_security_group_id = azurerm_network_security_group.jumphost.id
}

resource "azurerm_linux_virtual_machine" "jumphost" {
  name                            = "vm-techsprint-jumphost"
  location                        = var.location
  resource_group_name             = azurerm_resource_group.jumphost.name
  size                            = "Standard_B2s_v2"
  admin_username                  = "azureuser"
  admin_password                  = var.admin_password
  disable_password_authentication = false
  network_interface_ids           = [azurerm_network_interface.jumphost.id]
  tags                            = var.tags

  os_disk {
    name                 = "osdisk-techsprint-jumphost"
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = "almalinux"
    offer     = "almalinux-x86_64"
    sku       = "8-gen2"
    version   = "latest"
  }
}

output "jumphost_subnet_id" {
  description = "Subnet ID jumphost mreže"
  value       = azurerm_subnet.jumphost.id
}