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