variable "jumphost_network_id" {
  type = string
}

variable "image_name" {
  type    = string
  default = "Rocky Linux 9"
}

variable "flavor_small" {
  type    = string
  default = "m1.small"
}

variable "keypair_name" {
  type = string
}

variable "developer_project_ids" {
  description = "Mapa project_id-eva svih developera"
  type        = map(string)
}

variable "lead_password" {
  type      = string
  sensitive = true
  default   = "LeadPass2026!"
}

variable "tags" {
  type    = map(string)
  default = { project = "techsprint", environment = "testing" }
}
