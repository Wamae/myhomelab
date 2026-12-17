# Daily security scan: runs on the Pi, reads package lists from the PCs, reports to Telegram.
# The app itself is in services/security-scan.
locals {
  app = "${path.module}/../../services/security-scan"

  config = jsonencode(merge(jsondecode(file("${local.app}/config.json.example")), {
    pcs              = { for name, pc in var.pcs : name => pc.host }
    telegram_chat_id = var.telegram_chat_id
  }))
  known_hosts = join("", [for pc in var.pcs : "${pc.host} ${pc.host_key}\n"])
}

# Grype and Syft, at a fixed version and hash
resource "terraform_data" "tool" {
  for_each         = var.tools
  triggers_replace = [each.value, var.pi.host]

  connection {
    host        = var.pi.host
    user        = var.pi.user
    private_key = file(pathexpand(var.pi.key))
    host_key    = var.pi.host_key
  }

  provisioner "remote-exec" {
    inline = [
      "set -eu; d=$(mktemp -d); trap 'rm -rf $d' EXIT; cd $d",
      "curl -sfL --retry 3 -o t.tar.gz https://github.com/anchore/${each.key}/releases/download/v${each.value.version}/${each.key}_${each.value.version}_linux_arm64.tar.gz",
      "echo '${each.value.sha256}  t.tar.gz' | sha256sum -c -",
      "tar xzf t.tar.gz ${each.key}",
      "sudo install -m 755 ${each.key} /usr/local/bin/${each.key}",
    ]
  }
}

# The scanner, its user, its settings and its SSH key (made on the Pi, never leaves it)
resource "terraform_data" "scanner" {
  triggers_replace = {
    files = { for f in ["lab-scan", "lab-scan.service", "lab-scan.timer", "install-pi.sh"] : f => filesha256("${local.app}/${f}") }
    # Only a hash reaches the state, so the chat ID stays out of it and out of the plan
    config = nonsensitive(sha256("${local.config}${local.known_hosts}"))
    host   = var.pi.host
  }

  connection {
    host        = var.pi.host
    user        = var.pi.user
    private_key = file(pathexpand(var.pi.key))
    host_key    = var.pi.host_key
  }

  provisioner "remote-exec" {
    inline = ["rm -rf ~/.lab-scan-deploy && mkdir -m 700 ~/.lab-scan-deploy"]
  }
  provisioner "file" {
    source      = "${local.app}/"
    destination = ".lab-scan-deploy"
  }
  provisioner "file" {
    content     = local.config
    destination = ".lab-scan-deploy/config.json"
  }
  provisioner "file" {
    content     = local.known_hosts
    destination = ".lab-scan-deploy/known_hosts"
  }
  provisioner "remote-exec" {
    inline = ["sudo sh ~/.lab-scan-deploy/install-pi.sh; s=$?; rm -rf ~/.lab-scan-deploy; exit $s"]
  }

  depends_on = [terraform_data.tool]
}

# The read-only agent on each PC
resource "terraform_data" "agent" {
  for_each = var.pcs
  triggers_replace = {
    files = { for f in ["lab-scan-agent", "install-pc.sh"] : f => filesha256("${local.app}/${f}") }
    host  = each.value.host
    from  = var.pi.host
  }

  connection {
    host        = each.value.host
    user        = each.value.user
    private_key = file(pathexpand(each.value.key))
    host_key    = each.value.host_key
  }

  provisioner "file" {
    source      = "${local.app}/lab-scan-agent"
    destination = "/usr/local/sbin/lab-scan-agent"
  }
  provisioner "file" {
    source      = "${local.app}/install-pc.sh"
    destination = "/root/lab-scan-install.sh"
  }
  # Introduces the Pi and the PC to each other: public keys only
  provisioner "local-exec" {
    command = "${local.app}/pair.sh"
    environment = {
      PI     = "${var.pi.user}@${var.pi.host}"
      PI_KEY = pathexpand(var.pi.key)
      PC     = "${each.value.user}@${each.value.host}"
      PC_KEY = pathexpand(each.value.key)
    }
  }

  depends_on = [terraform_data.scanner]
}
