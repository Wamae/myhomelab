#!/bin/sh
# Lets the Pi's scan key run lab-scan-agent on this PC, and nothing else. Safe to repeat.
# Usage: install-pc.sh <pi address> <public key>
set -eu
file=/root/.ssh/authorized_keys.local   # this PC only; the main file is shared by the cluster
tmp=$(mktemp)
{ grep -v ' lab-scan-pi$' "$file" || true
  echo "command=\"/usr/local/sbin/lab-scan-agent\",from=\"$1\",no-pty,no-port-forwarding,no-agent-forwarding,no-X11-forwarding $2"
} > "$tmp"
[ "$(wc -l < "$tmp")" -ge "$(grep -vc ' lab-scan-pi$' "$file")" ]
cat "$tmp" > "$file"
rm -f "$tmp" /root/lab-scan-install.sh
chmod 755 /usr/local/sbin/lab-scan-agent
