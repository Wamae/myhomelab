variable "pcs" {
  description = "The Proxmox PCs, by name; the photo app runs on node-01"
  type        = map(object({ host = string, user = string, key = string, host_key = string }))
}

variable "photos_address" {
  description = "CT 108's address, CIDR form"
  type        = string
}

variable "gateway" {
  type = string
}

variable "dns" {
  type = string
}
