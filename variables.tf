variable "subscription_id" {
  description = "Azure Subscription ID"
  type        = string
}

variable "location" {
  description = "Azure regija"
  type        = string
  default     = "francecentral"
}

variable "project_tags" {
  description = "Tagovi za sve resurse"
  type        = map(string)
  default     = {
    project     = "techsprint"
    environment = "testing"
  }
}

variable "users" {
  description = "Lista korisnika iz CSV-a"
  type = list(object({
    ime     = string
    prezime = string
    rola    = string
  }))
}

variable "admin_password" {
  description = "Admin lozinka za sve VM-ove"
  type        = string
  sensitive   = true
}