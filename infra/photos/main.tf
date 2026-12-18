# Immich, the photo app: CT 108 on node-01, set up from node-01 with pct, so the container needs
# no SSH server. The files are in services/photos.
locals {
  app  = "${path.module}/../../services/photos"
  node = var.pcs["node-01"]
}

resource "terraform_data" "photos" {
  triggers_replace = {
    files   = { for f in ["create-ct.sh", "install-ct.sh", "docker-compose.yml", ".env.example"] : f => filesha256("${local.app}/${f}") }
    address = [local.node.host, var.photos_address, var.gateway, var.dns]
  }

  connection {
    host        = local.node.host
    user        = local.node.user
    private_key = file(pathexpand(local.node.key))
    host_key    = local.node.host_key
  }

  provisioner "remote-exec" {
    inline = ["rm -rf /root/.photos-deploy && mkdir -m 700 /root/.photos-deploy"]
  }
  provisioner "file" {
    source      = "${local.app}/"
    destination = "/root/.photos-deploy"
  }
  provisioner "remote-exec" {
    inline = [
      "set -e; d=/root/.photos-deploy; trap 'rm -rf $d' EXIT",
      "sh $d/create-ct.sh ${var.photos_address} ${var.gateway} ${var.dns}",
      "for i in $(seq 30); do pct exec 108 -- true 2>/dev/null && break; sleep 2; done",
      "pct exec 108 -- env LC_ALL=C.UTF-8 mkdir -p /opt/photos",
      "for f in docker-compose.yml .env.example install-ct.sh; do pct push 108 $d/$f /opt/photos/$f; done",
      "pct exec 108 -- env LC_ALL=C.UTF-8 sh /opt/photos/install-ct.sh",
    ]
  }
}
