# The homelab, deployed with OpenTofu. Run it through the pipeline: `just deploy`.
# Managed so far: the security scanner, the backup drive, the photo app, the smart-device Wi-Fi and DocuSeal; other services move in one at a time.
#
# No providers are downloaded: everything uses OpenTofu's built-in terraform_data over SSH.
# Trade-off: OpenTofu redeploys when a file in this repo changes, but doesn't notice edits made
# directly on a machine. `tofu apply -replace=<resource>` puts those back.
terraform {
  required_version = ">= 1.10"

  # Holds only file hashes and addresses, no secrets. In private/, so never in git.
  backend "local" {
    path = "../private/tofu/homelab.tfstate"
  }
}

module "security_scan" {
  source           = "./security-scan"
  pi               = var.pi
  pcs              = var.pcs
  telegram_chat_id = var.telegram_chat_id
}

module "backup" {
  source           = "./backup"
  pcs              = var.pcs
  home_network     = var.home_network
  telegram_chat_id = var.telegram_chat_id
}

module "photos" {
  source         = "./photos"
  pcs            = var.pcs
  photos_address = var.photos_address
  gateway        = var.gateway
  dns            = var.dns
}

module "smart_wifi" {
  source  = "./smart-wifi"
  pi      = var.pi
  address = var.smart_wifi_address
  ssid    = var.smart_wifi_ssid
  country = var.wifi_country
}

module "docuseal" {
  source    = "./docuseal"
  pcs       = var.pcs
  address   = var.docuseal_address
  gateway   = var.gateway
  dns       = var.dns
  link_host = var.docuseal_link_host
}
