# The smart-device Wi-Fi: the Pi's built-in Wi-Fi as a separate, internet-only network.
# The files are in services/smart-wifi.
locals {
  app = "${path.module}/../../services/smart-wifi"
  files = ["install-pi.sh", "smart-wifi.nft", "smart-wifi-firewall.service", "smart-wifi-dhcp.service",
  "smart-wifi-metrics", "smart-wifi-metrics.service", "smart-wifi-metrics.timer"]
}

resource "terraform_data" "smart_wifi" {
  triggers_replace = {
    files    = { for f in local.files : f => filesha256("${local.app}/${f}") }
    settings = [var.pi.host, var.address, var.ssid, var.country, var.channel]
  }

  connection {
    host        = var.pi.host
    user        = var.pi.user
    private_key = file(pathexpand(var.pi.key))
    host_key    = var.pi.host_key
  }

  provisioner "remote-exec" {
    inline = ["rm -rf ~/.smart-wifi-deploy && mkdir -m 700 ~/.smart-wifi-deploy"]
  }
  provisioner "file" {
    source      = "${local.app}/"
    destination = ".smart-wifi-deploy"
  }
  provisioner "remote-exec" {
    inline = [
      "sudo sh ~/.smart-wifi-deploy/install-pi.sh '${var.address}' '${var.ssid}' '${var.country}' '${var.channel}'; s=$?; rm -rf ~/.smart-wifi-deploy; exit $s",
    ]
  }
}
