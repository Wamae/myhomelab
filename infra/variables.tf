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
