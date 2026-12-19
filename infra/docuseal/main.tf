# DocuSeal, document signing: CT 109 on node-02 with failover to node-01, set up with pct, so the container needs
# no SSH server. The files are in services/docuseal.
locals {
  app  = "${path.module}/../../services/docuseal"
  node = var.pcs["node-02"]
}

resource "terraform_data" "docuseal" {
  triggers_replace = {
    files   = { for f in ["create-ct.sh", "install-ct.sh", "docker-compose.yml", ".env.example"] : f => filesha256("${local.app}/${f}") }
    address = [local.node.host, var.address, var.gateway, var.dns, var.link_host]
  }

  connection {
    host        = local.node.host
    user        = local.node.user
    private_key = file(pathexpand(local.node.key))
    host_key    = local.node.host_key
  }

  provisioner "remote-exec" {
    inline = ["rm -rf /root/.docuseal-deploy && mkdir -m 700 /root/.docuseal-deploy"]
  }
  provisioner "file" {
    source      = "${local.app}/"
    destination = "/root/.docuseal-deploy"
  }
  provisioner "remote-exec" {
    inline = [
      "set -e; d=/root/.docuseal-deploy; trap 'rm -rf $d' EXIT",
      "sh $d/create-ct.sh ${var.address} ${var.gateway} ${var.dns}",
      "for i in $(seq 30); do pct exec 109 -- true 2>/dev/null && break; sleep 2; done",
      "pct exec 109 -- env LC_ALL=C.UTF-8 mkdir -p /opt/docuseal",
      "for f in docker-compose.yml .env.example install-ct.sh; do pct push 109 $d/$f /opt/docuseal/$f; done",
      "pct exec 109 -- env LC_ALL=C.UTF-8 sh /opt/docuseal/install-ct.sh ${var.link_host}",
    ]
  }
}
