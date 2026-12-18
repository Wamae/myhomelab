variable "pcs" {
  description = "The Proxmox PCs, by name; node-01 holds the backup drive"
  type        = map(object({ host = string, user = string, key = string, host_key = string }))
}

variable "home_network" {
  type = string
}

variable "telegram_chat_id" {
  type      = string
  sensitive = true
}
