variable "pi" {
  type = object({ host = string, user = string, key = string, host_key = string })
}

variable "pcs" {
  type = map(object({ host = string, user = string, key = string, host_key = string }))
}

variable "telegram_chat_id" {
  type      = string
  sensitive = true
}

# Before raising a version: wait two weeks after its release, and check the signature on its
# checksums file with cosign. The hash below is what protects the Pi.
variable "tools" {
  type = map(object({ version = string, sha256 = string }))
  default = {
    grype = { version = "0.122.1", sha256 = "819e5be3d9516432fedb7b6b56df7306c3a16607606dfc05826eefbb00e471da" }
    syft  = { version = "1.57.2", sha256 = "8efe605309c98798e1ee0cffdcf8c05ca26819b4cd44c0b03650f1e963e9bdb6" }
  }
}
