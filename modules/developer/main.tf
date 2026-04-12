resource "azurerm_resource_group" "dev" {
  name     = "rg-techsprint-dev-${var.ime}${var.prezime}"
  location = var.location
  tags     = var.tags
}

# VNet izolirana po developeru
resource "azurerm_virtual_network" "dev" {
  name                = "vnet-techsprint-dev-${var.ime}${var.prezime}"
  location            = var.location
  resource_group_name = azurerm_resource_group.dev.name
  address_space       = [var.vnet_cidr]
  tags                = var.tags
}

resource "azurerm_subnet" "dev" {
  name                 = "snet-techsprint-dev-${var.ime}${var.prezime}"
  resource_group_name  = azurerm_resource_group.dev.name
  virtual_network_name = azurerm_virtual_network.dev.name
  address_prefixes     = [var.subnet_cidr]
}

# NSG za developer VM-ove - samo SSH s jumphost-a
resource "azurerm_network_security_group" "dev" {
  name                = "nsg-techsprint-dev-${var.ime}${var.prezime}"
  location            = var.location
  resource_group_name = azurerm_resource_group.dev.name
  tags                = var.tags

  security_rule {
    name                       = "allow-ssh-from-jumphost"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "22"
    source_address_prefix      = var.jumphost_vnet_cidr
    destination_address_prefix = "*"
  }

  security_rule {
    name                       = "allow-http-lb"
    priority                   = 110
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "80"
    source_address_prefix      = var.jumphost_vnet_cidr
    destination_address_prefix = "*"
  }

  security_rule {
    name                       = "allow-https-lb"
    priority                   = 120
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "443"
    source_address_prefix      = var.jumphost_vnet_cidr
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

# VNet Peering - developer VNet <-> jumphost VNet
resource "azurerm_virtual_network_peering" "dev_to_jumphost" {
  name                      = "peer-dev-${var.ime}${var.prezime}-to-jumphost"
  resource_group_name       = azurerm_resource_group.dev.name
  virtual_network_name      = azurerm_virtual_network.dev.name
  remote_virtual_network_id = var.jumphost_vnet_id
  allow_forwarded_traffic   = true
}

resource "azurerm_virtual_network_peering" "jumphost_to_dev" {
  name                      = "peer-jumphost-to-dev-${var.ime}${var.prezime}"
  resource_group_name       = var.jumphost_resource_group_name
  virtual_network_name      = var.jumphost_vnet_name
  remote_virtual_network_id = azurerm_virtual_network.dev.id
  allow_forwarded_traffic   = true
}

# NIC za Moodle VM 1
resource "azurerm_network_interface" "moodle1" {
  name                = "nic-techsprint-${var.ime}${var.prezime}-moodle1"
  location            = var.location
  resource_group_name = azurerm_resource_group.dev.name
  tags                = var.tags

  ip_configuration {
    name                          = "ipconfig-moodle1"
    subnet_id                     = azurerm_subnet.dev.id
    private_ip_address_allocation = "Dynamic"
  }
}

resource "azurerm_network_interface_security_group_association" "moodle1" {
  network_interface_id      = azurerm_network_interface.moodle1.id
  network_security_group_id = azurerm_network_security_group.dev.id
}

# NIC za Moodle VM 2
resource "azurerm_network_interface" "moodle2" {
  count               = var.enable_second_moodle ? 1 : 0
  name                = "nic-techsprint-${var.ime}${var.prezime}-moodle2"
  location            = var.location
  resource_group_name = azurerm_resource_group.dev.name
  tags                = var.tags

  ip_configuration {
    name                          = "ipconfig-moodle2"
    subnet_id                     = azurerm_subnet.dev.id
    private_ip_address_allocation = "Dynamic"
  }
}

resource "azurerm_network_interface_security_group_association" "moodle2" {
  count                     = var.enable_second_moodle ? 1 : 0
  network_interface_id      = azurerm_network_interface.moodle2[0].id
  network_security_group_id = azurerm_network_security_group.dev.id
}

# Moodle VM 1
resource "azurerm_linux_virtual_machine" "moodle1" {
  name                            = "vm-techsprint-${var.ime}${var.prezime}-moodle1"
  location                        = var.location
  resource_group_name             = azurerm_resource_group.dev.name
  size                            = "Standard_B2s_v2"
  admin_username                  = "azureuser"
  admin_password                  = var.admin_password
  disable_password_authentication = false
  network_interface_ids           = [azurerm_network_interface.moodle1.id]
  tags                            = var.tags

  os_disk {
    name                 = "osdisk-techsprint-${var.ime}${var.prezime}-moodle1"
    caching              = "ReadWrite"
    storage_account_type = "Premium_LRS"
    disk_size_gb         = 30
  }

  source_image_reference {
    publisher = "almalinux"
    offer     = "almalinux-x86_64"
    sku       = "8-gen2"
    version   = "latest"
  }
}

# Data disk za Moodle VM 1
resource "azurerm_managed_disk" "moodle1_data" {
  name                 = "datadisk-techsprint-${var.ime}${var.prezime}-moodle1"
  location             = var.location
  resource_group_name  = azurerm_resource_group.dev.name
  storage_account_type = "Premium_LRS"
  create_option        = "Empty"
  disk_size_gb         = 64
  tags                 = var.tags
}

resource "azurerm_virtual_machine_data_disk_attachment" "moodle1_data" {
  managed_disk_id    = azurerm_managed_disk.moodle1_data.id
  virtual_machine_id = azurerm_linux_virtual_machine.moodle1.id
  lun                = 0
  caching            = "ReadWrite"
}

# Moodle VM 2
resource "azurerm_linux_virtual_machine" "moodle2" {
  count               = var.enable_second_moodle ? 1 : 0
  name                            = "vm-techsprint-${var.ime}${var.prezime}-moodle2"
  location                        = var.location
  resource_group_name             = azurerm_resource_group.dev.name
  size                            = "Standard_B2s_v2"
  admin_username                  = "azureuser"
  admin_password                  = var.admin_password
  disable_password_authentication = false
  network_interface_ids           = [azurerm_network_interface.moodle2[0].id]
  tags                            = var.tags

  os_disk {
    name                 = "osdisk-techsprint-${var.ime}${var.prezime}-moodle2"
    caching              = "ReadWrite"
    storage_account_type = "Premium_LRS"
    disk_size_gb         = 30
  }

  source_image_reference {
    publisher = "almalinux"
    offer     = "almalinux-x86_64"
    sku       = "8-gen2"
    version   = "latest"
  }
}

# Data disk za Moodle VM 2
resource "azurerm_managed_disk" "moodle2_data" {
  count               = var.enable_second_moodle ? 1 : 0
  name                 = "datadisk-techsprint-${var.ime}${var.prezime}-moodle2"
  location             = var.location
  resource_group_name  = azurerm_resource_group.dev.name
  storage_account_type = "Premium_LRS"
  create_option        = "Empty"
  disk_size_gb         = 64
  tags                 = var.tags
}

resource "azurerm_virtual_machine_data_disk_attachment" "moodle2_data" {
  count               = var.enable_second_moodle ? 1 : 0
  managed_disk_id    = azurerm_managed_disk.moodle2_data[0].id
  virtual_machine_id = azurerm_linux_virtual_machine.moodle2[0].id
  lun                = 0
  caching            = "ReadWrite"
}

# Storage Account za objektnu pohranu (Blob - Moodle fileovi)
resource "azurerm_storage_account" "blob" {
  name                     = "st${var.ime}${var.prezime}blob"
  resource_group_name      = azurerm_resource_group.dev.name
  location                 = var.location
  account_tier             = "Standard"
  account_replication_type = "LRS"
  tags                     = var.tags
}

resource "azurerm_storage_container" "moodle_files" {
  name                  = "moodle-files"
  storage_account_name  = azurerm_storage_account.blob.name
  container_access_type = "private"
}

# Storage Account za datotečnu pohranu (Files - backupi)
resource "azurerm_storage_account" "files" {
  name                     = "st${var.ime}${var.prezime}files"
  resource_group_name      = azurerm_resource_group.dev.name
  location                 = var.location
  account_tier             = "Standard"
  account_replication_type = "LRS"
  tags                     = var.tags
}

resource "azurerm_storage_share" "backup" {
  name                 = "moodle-backup"
  storage_account_name = azurerm_storage_account.files.name
  quota                = 50
}

# Managed Identity za VM-ove (least-privilege pristup storageu)
resource "azurerm_user_assigned_identity" "dev" {
  name                = "id-techsprint-dev-${var.ime}${var.prezime}"
  resource_group_name = azurerm_resource_group.dev.name
  location            = var.location
  tags                = var.tags
}

# RBAC - identity dobiva pristup samo svom blob storageu
resource "azurerm_role_assignment" "blob_contributor" {
  scope                = azurerm_storage_account.blob.id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = azurerm_user_assigned_identity.dev.principal_id
}

resource "azurerm_role_assignment" "files_contributor" {
  scope                = azurerm_storage_account.files.id
  role_definition_name = "Storage File Data SMB Share Contributor"
  principal_id         = azurerm_user_assigned_identity.dev.principal_id
}

# Load Balancer za dvije Moodle instance
resource "azurerm_lb" "moodle" {
  name                = "lb-techsprint-${var.ime}${var.prezime}-moodle"
  location            = var.location
  resource_group_name = azurerm_resource_group.dev.name
  sku                 = "Standard"
  tags                = var.tags

  frontend_ip_configuration {
    name                          = "fe-moodle"
    subnet_id                     = azurerm_subnet.dev.id
    private_ip_address_allocation = "Dynamic"
  }
}

resource "azurerm_lb_backend_address_pool" "moodle" {
  name            = "bep-techsprint-${var.ime}${var.prezime}-moodle"
  loadbalancer_id = azurerm_lb.moodle.id
}

resource "azurerm_lb_probe" "moodle" {
  name            = "probe-http-moodle"
  loadbalancer_id = azurerm_lb.moodle.id
  protocol        = "Http"
  port            = 80
  request_path    = "/"
}

resource "azurerm_lb_rule" "moodle_http" {
  name                           = "rule-http-moodle"
  loadbalancer_id                = azurerm_lb.moodle.id
  protocol                       = "Tcp"
  frontend_port                  = 80
  backend_port                   = 80
  frontend_ip_configuration_name = "fe-moodle"
  backend_address_pool_ids       = [azurerm_lb_backend_address_pool.moodle.id]
  probe_id                       = azurerm_lb_probe.moodle.id
}

resource "azurerm_network_interface_backend_address_pool_association" "moodle1" {
  network_interface_id    = azurerm_network_interface.moodle1.id
  ip_configuration_name   = "ipconfig-moodle1"
  backend_address_pool_id = azurerm_lb_backend_address_pool.moodle.id
}

resource "azurerm_network_interface_backend_address_pool_association" "moodle2" {
  count               = var.enable_second_moodle ? 1 : 0
  network_interface_id    = azurerm_network_interface.moodle2[0].id
  ip_configuration_name   = "ipconfig-moodle2"
  backend_address_pool_id = azurerm_lb_backend_address_pool.moodle.id
}