variable "external_network_id" {
  type = string
}

variable "external_network_name" {
  type    = string
  default = "public"
}

variable "image_name" {
  type    = string
  default = "Rocky Linux 9"
}

variable "flavor_small" {
  type    = string
  default = "m1.small"
}

variable "ssh_public_key" {
  type = string
}

variable "tags" {
  type    = map(string)
  default = { project = "techsprint", environment = "testing" }
}
