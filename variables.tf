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

# ── OpenStack varijable ────────────────────────────────────

variable "deploy_openstack" {
  description = "Postavi na true za OpenStack deployment"
  type        = bool
  default     = false
}

variable "os_auth_url" {
  description = "OpenStack Keystone auth URL"
  type        = string
  default     = "http://172.16.0.2:5000/v3"
}

variable "os_username" {
  description = "OpenStack admin korisnik"
  type        = string
  default     = "admin"
}

variable "os_password" {
  description = "OpenStack admin lozinka"
  type        = string
  sensitive   = true
  default     = "TechSprint2026!"
}

variable "os_tenant_name" {
  description = "OpenStack admin projekt"
  type        = string
  default     = "admin"
}

variable "os_domain_name" {
  description = "OpenStack domena"
  type        = string
  default     = "Default"
}

variable "os_region" {
  description = "OpenStack regija"
  type        = string
  default     = "RegionOne"
}

variable "os_external_network" {
  description = "Ime external mreže za floating IP-ove"
  type        = string
  default     = "public"
}

variable "os_ssh_public_key" {
  description = "SSH public key za OpenStack VM-ove"
  type        = string
  default     = ""
}