#!/bin/sh
# The smart-device Wi-Fi on the Pi's built-in Wi-Fi (wlan0). Run by OpenTofu (infra/smart-wifi) as root;
# safe to repeat. Usage: install-pi.sh <address/24> <network name> <country code> <channel>
#
# The Wi-Fi password is made here the first time and kept in /etc/smart-wifi/psk; an encrypted copy is
# in secrets/ (`lab-secrets pull smart-wifi`).
set -eu
cd "$(dirname "$0")"
address=$1 ssid=$2 country=$3 channel=$4
case $address in */24) ;; *) echo "install-pi.sh: the address must be a /24, e.g. 192.168.X.1/24" >&2; exit 1 ;; esac
ip=${address%/*}
base=${ip%.*}

install -d -m 755 /etc/smart-wifi
install -d -m 755 -o dnsmasq /var/lib/smart-wifi
# Readable by the deploying user, so `lab-secrets pull` can keep a copy
if [ ! -s /etc/smart-wifi/psk ]; then
  (umask 077; head -c 32 /dev/urandom | base64 | tr -dc 'A-Za-z0-9' | head -c 20 > /etc/smart-wifi/psk)
fi
chown "${SUDO_USER:-root}" /etc/smart-wifi/psk
chmod 600 /etc/smart-wifi/psk
psk=$(cat /etc/smart-wifi/psk)

# The firewall first, so the network is never up without it
install -m 644 smart-wifi.nft /etc/smart-wifi/smart-wifi.nft
/usr/sbin/nft -c -f /etc/smart-wifi/smart-wifi.nft
cat > /etc/smart-wifi/dnsmasq.conf << EOF
# DHCP only (port=0): DNS is Pi-hole's, on the same address
port=0
interface=wlan0
bind-dynamic
user=dnsmasq
dhcp-authoritative
dhcp-range=$base.50,$base.199,255.255.255.0,12h
dhcp-option=option:router,$ip
dhcp-option=option:dns-server,$ip
dhcp-leasefile=/var/lib/smart-wifi/leases
EOF
install -m 755 smart-wifi-metrics /usr/local/sbin/smart-wifi-metrics
install -m 644 smart-wifi-firewall.service smart-wifi-dhcp.service smart-wifi-metrics.service smart-wifi-metrics.timer /etc/systemd/system/
systemctl daemon-reload
systemctl enable -q smart-wifi-firewall.service smart-wifi-dhcp.service
systemctl enable -q --now smart-wifi-metrics.timer
systemctl restart smart-wifi-firewall.service

# Wi-Fi rules of the country the Pi is in (channels and power)
raspi-config nonint do_wifi_country "$country"
nmcli radio wifi on

# The network itself. WPA2 with AES, which every smart device supports; 2.4 GHz, which most only have.
# AP isolation: devices on it can't reach each other, only the Pi (and through it, the internet).
nmcli connection delete smart-wifi > /dev/null 2>&1 || true
nmcli connection add type wifi ifname wlan0 con-name smart-wifi autoconnect yes ssid "$ssid" \
  802-11-wireless.mode ap 802-11-wireless.band bg 802-11-wireless.channel "$channel" \
  802-11-wireless.powersave 2 802-11-wireless.ap-isolation 1 \
  wifi-sec.key-mgmt wpa-psk wifi-sec.proto rsn wifi-sec.pairwise ccmp wifi-sec.group ccmp \
  wifi-sec.pmf disable wifi-sec.psk "$psk" \
  ipv4.method manual ipv4.addresses "$address" ipv6.method disabled > /dev/null
nmcli connection up smart-wifi > /dev/null

systemctl restart smart-wifi-dhcp.service

# node_exporter reports the DHCP service's state along with Pi-hole's and Tailscale's
f=/etc/default/prometheus-node-exporter
if ! grep -q smart-wifi-dhcp "$f"; then
  sed -i 's/unit-include=(pihole-FTL|/unit-include=(smart-wifi-dhcp|pihole-FTL|/' "$f"
  systemctl restart prometheus-node-exporter
fi
echo "smart-wifi: '$ssid' on channel $channel, devices get $base.50-$base.199"
