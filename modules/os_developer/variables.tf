variable "ime" {
  type = string
}

variable "prezime" {
  type = string
}

variable "index" {
  description = "Redni broj developera (0,1,2...) - određuje CIDR blok 10.{index+1}.0.0/24"
  type        = number
}

variable "jumphost_network_id" {
  type = string
}

variable "router_id" {
  type = string
}

variable "external_network_id" {
  type = string
}

variable "image_name" {
  type    = string
  default = "Rocky Linux 9"
}

variable "flavor_medium" {
  type    = string
  default = "m1.medium"
}

variable "keypair_name" {
  type = string
}

variable "os_auth_url" {
  type = string
}

variable "dev_password" {
  description = "Lozinka za Keystone korisnika"
  type        = string
  sensitive   = true
  default     = "DevPass2026!"
}

variable "tags" {
  type    = map(string)
  default = { project = "techsprint", environment = "testing" }
}
