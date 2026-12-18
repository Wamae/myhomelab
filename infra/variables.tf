# Real values: private/tofu/homelab.tfvars (example: homelab.tfvars.example)
variable "pi" {
  description = "The Raspberry Pi: where the scanner runs"
  type        = object({ host = string, user = string, key = string, host_key = string })
}

variable "pcs" {
  description = "The Proxmox PCs, by name"
  type        = map(object({ host = string, user = string, key = string, host_key = string }))
}

variable "telegram_chat_id" {
  type      = string
  sensitive = true
}

variable "home_network" {
  description = "The home network in CIDR form; may use the NAS shares"
  type        = string
}

variable "photos_address" {
  description = "The photo app's container (CT 108), CIDR form"
  type        = string
}

variable "gateway" {
  description = "The router's address"
  type        = string
}

variable "dns" {
  description = "The DNS server for containers (Pi-hole)"
  type        = string
}
