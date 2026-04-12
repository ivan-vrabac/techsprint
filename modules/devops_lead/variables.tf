variable "location" {
  type = string
}

variable "tags" {
  type = map(string)
}

variable "admin_password" {
  type      = string
  sensitive = true
}

variable "jumphost_subnet_id" {
  type        = string
  description = "Subnet ID jumphost VNet-a gdje ce biti lead VM"
}

variable "developer_resource_group_ids" {
  type        = map(string)
  description = "Mapa resource group ID-eva svih developera (kljuc = ime, vrijednost = ID)"
}

variable "subscription_id" {
  type        = string
  description = "Azure Subscription ID"
}