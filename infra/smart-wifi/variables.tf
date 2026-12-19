variable "pi" {
  description = "The Raspberry Pi, whose built-in Wi-Fi becomes the smart-device network"
  type        = object({ host = string, user = string, key = string, host_key = string })
}

variable "address" {
  description = "The Pi's address on the smart-device network, a /24 of its own (not the home network)"
  type        = string
}

variable "ssid" {
  description = "The smart-device network's name"
  type        = string
  validation {
    condition     = can(regex("^[ -&(-~]{1,32}$", var.ssid))
    error_message = "Use up to 32 plain (ASCII) characters, no single quote: the name is passed to the Pi in single quotes."
  }
}

variable "country" {
  description = "Two-letter country code, for the Wi-Fi channels and power allowed there"
  type        = string
}

variable "channel" {
  description = "2.4 GHz channel: 1, 6 or 11, whichever the neighbours use least"
  type        = number
  default     = 1
}
