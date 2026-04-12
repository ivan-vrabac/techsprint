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

variable "ime" {
  type = string
}

variable "prezime" {
  type = string
}

variable "vnet_cidr" {
  type        = string
  description = "CIDR blok za developer VNet"
}

variable "subnet_cidr" {
  type        = string
  description = "CIDR blok za developer subnet"
}

variable "jumphost_vnet_id" {
  type        = string
  description = "VNet ID jumphost-a za peering"
}

variable "jumphost_vnet_name" {
  type        = string
  description = "VNet naziv jumphost-a za peering"
}

variable "jumphost_vnet_cidr" {
  type        = string
  description = "CIDR jumphost VNet-a za NSG pravila"
  default     = "10.0.0.0/24"
}

variable "jumphost_resource_group_name" {
  type        = string
  description = "Resource group jumphost-a za peering"
}

variable "enable_second_moodle" {
  type    = bool
  default = true
}