variable "pcs" {
  description = "The Proxmox PCs, by name; DocuSeal runs on node-02, with node-01 as standby"
  type        = map(object({ host = string, user = string, key = string, host_key = string }))
}

variable "address" {
  description = "CT 109's address, CIDR form"
  type        = string
}

variable "gateway" {
  type = string
}

variable "dns" {
  type = string
}

variable "link_host" {
  description = "The address signing links are built with: the Pi's Tailscale name and port 8447"
  type        = string
}
