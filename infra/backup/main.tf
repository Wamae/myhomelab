# The backup drive and the NAS shares on node-01: NFS, Samba, Proxmox storage, the nightly backup job,
# lab-backup with its plug-in rule and timers, and the firewall rules.
# The files themselves are in services/backup. The drive's encrypted pool is made once by hand
# (see docs/storage-and-backups.md), because creating it erases the disk.
locals {
  app  = "${path.module}/../../services/backup"
  node = var.pcs["node-01"]
}

resource "terraform_data" "node01" {
  triggers_replace = {
    files = { for f in fileset(local.app, "*") : f => filesha256("${local.app}/${f}") }
    hosts = [local.node.host, var.pcs["node-02"].host, var.home_network]
    # Only a hash reaches the state
    chat = nonsensitive(sha256(var.telegram_chat_id))
  }

  connection {
    host        = local.node.host
    user        = local.node.user
    private_key = file(pathexpand(local.node.key))
    host_key    = local.node.host_key
  }

  provisioner "remote-exec" {
    inline = ["rm -rf /root/.lab-backup-deploy && mkdir -m 700 /root/.lab-backup-deploy"]
  }
  provisioner "file" {
    source      = "${local.app}/"
    destination = "/root/.lab-backup-deploy"
  }
  provisioner "remote-exec" {
    inline = ["sh /root/.lab-backup-deploy/install-node01.sh ${local.node.host} ${var.pcs["node-02"].host} ${var.home_network} ${var.telegram_chat_id}; s=$?; rm -rf /root/.lab-backup-deploy; exit $s"]
  }
}
