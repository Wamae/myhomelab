# 📶 Smart-device Wi-Fi

[🏠 README](https://github.com/Wamae/myhomelab/blob/main/README.md) · [📚 All docs](README.md)

Smart devices (the washing machine, and later TVs, plugs or cameras) run software nobody here can check or
update. They get a Wi-Fi network of their own, from the Pi, that reaches **the internet and nothing else**:
not the PCs, not the Pi, not phones or laptops in the house. Everything they do is logged and watched.

```mermaid
graph LR
    D["🧺 Smart devices"] -->|"smart-device Wi-Fi"| P["🍓 Pi<br/>firewall, DHCP, Pi-hole"]
    P -->|"internet only"| R["🌍 Router → internet"]
    P -.->|"❌ refused, logged, alert"| H["🏠 Home network,<br/>Tailscale, the Pi"]
    A["📱 Maker's app"] -->|"through the maker's cloud"| R
```

## 📲 Adding a device

1. On the device, or in the maker's app, pick the smart-device Wi-Fi. Its name and password are in the
   password manager (the name is `smart_wifi_ssid` in the private settings, the password is encrypted in
   `secrets/smart-wifi.enc`).
2. If the app wants the phone on the same network while it sets the device up, join the phone to
   the smart-device Wi-Fi for those few minutes, then move it back to the home Wi-Fi. The app keeps working from
   anywhere afterwards, through the maker's cloud.
3. A Telegram message says a new device joined, with its name and hardware (MAC) address. **If it isn't
   yours, change the Wi-Fi password** (below).

It's a 2.4 GHz network, which every smart device supports. It comes from the Pi's small built-in antenna,
so it reaches about one or two rooms from the Pi. A USB Wi-Fi adapter with an antenna can extend it.

## 🧱 What a device on it may do

| To | Allowed |
| --- | --- |
| 🌍 The internet | ✅ Yes, through the Pi |
| 🔎 DNS | ✅ Only through Pi-hole: every lookup is logged and ad or tracking domains are blocked. A device that brings its own DNS server is sent to Pi-hole anyway |
| 🏠 Home network, PCs, phones, laptops | ❌ Refused |
| 🍓 The Pi (SSH, web pages, anything but DHCP and DNS) | ❌ Refused |
| 🔐 Tailscale | ❌ Refused |
| 📶 Other devices on the same Wi-Fi | ❌ Blocked by the Wi-Fi itself (AP isolation): a hacked plug can't reach the washing machine |
| ↩️ Anything starting a connection *to* a device | ❌ Refused, from the house and from the internet |

Refused attempts are counted per device and logged on the Pi (`journalctl -k | grep smart-wifi`).

## 📊 What is watched

| What | Where |
| --- | --- |
| Which device looked up which site | Pi-hole's **Query log**, filtered by the device's address |
| Devices, traffic and refused attempts | Prometheus: `smart_wifi_device_*` metrics, by device name and MAC |
| `SmartWifiNewDevice` (news) | A device joined for the first time |
| `SmartDeviceRefused` (warning) | A device tried to reach the home network or the Pi |
| `SmartWifiDown` (warning) | The network or its DHCP stopped, so smart devices are offline |

## 🛠️ Looking after it

| Situation | What to do |
| --- | --- |
| 🔑 Change the password | On the Pi: write the new one to `/etc/smart-wifi/psk`, then `sudo nmcli con modify smart-wifi wifi-sec.psk "$(cat /etc/smart-wifi/psk)" && sudo nmcli con up smart-wifi`. On the Mac: `scripts/lab-secrets pull smart-wifi`. Every device has to join again |
| 🏷️ Rename the network, change the channel | `smart_wifi_ssid` in `private/tofu/homelab.tfvars`, the channel in [`infra/smart-wifi`](https://github.com/Wamae/myhomelab/tree/main/infra/smart-wifi), then `just deploy` |
| 📵 A device can't connect | Is it within range of the Pi? Is it on 2.4 GHz? `nmcli con show --active` on the Pi should list `smart-wifi` |
| 🚨 `SmartDeviceRefused` keeps firing | See what it tried: `journalctl -k --since -1h \| grep smart-wifi`. Some devices just look for others on the network; if it keeps probing, take it off |

## ⚙️ How it is built

- **Wi-Fi:** NetworkManager runs the Pi's `wlan0` as an access point, WPA2 with AES, on its own `/24`
  (`192.168.X.X`), separate from the home network. The country is set so channels and power are legal.
- **Firewall:** an nftables table of its own, `inet smart_wifi`, loaded before the network starts, so the
  network is never up without it. It touches only `wlan0` traffic; the Pi's other rules are unchanged.
- **DHCP:** a separate `dnsmasq` on `wlan0` only, with DNS off (`port=0`). Pi-hole keeps DNS, and Pi-hole's own
  DHCP stays off.
- **Metrics:** `smart-wifi-metrics` runs every minute and writes `smart_wifi.prom` for node_exporter.
- **Deployed** with [OpenTofu](deploying.md) from
  [`services/smart-wifi/`](https://github.com/Wamae/myhomelab/tree/main/services/smart-wifi). The password is made
  on the Pi the first time and never passes through OpenTofu's state.
