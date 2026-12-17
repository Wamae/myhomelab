#!/bin/sh
# Installs the scanner on the Pi. Run by OpenTofu (infra/security-scan) as root; safe to repeat.
set -eu
cd "$(dirname "$0")"
id lab-scan >/dev/null 2>&1 || useradd --system --home-dir /var/lib/lab-scan --shell /usr/sbin/nologin lab-scan
install -d -m 750 -g lab-scan /etc/lab-scan
install -m 640 -g lab-scan config.json /etc/lab-scan/config.json
[ -e /etc/lab-scan/ssh_key ] || ssh-keygen -q -t ed25519 -N '' -C lab-scan-pi -f /etc/lab-scan/ssh_key
install -m 644 known_hosts /etc/lab-scan/known_hosts
# Filled in by `lab-secrets push scan-token`, which logs in as the deploying user
[ -e /etc/lab-scan/telegram_token ] || install -m 600 -o "${SUDO_USER:-root}" /dev/null /etc/lab-scan/telegram_token
chmod 751 /etc/lab-scan
install -m 755 lab-scan /usr/local/bin/lab-scan
install -m 644 lab-scan.service lab-scan.timer /etc/systemd/system/
systemctl daemon-reload
systemctl enable --now lab-scan.timer
