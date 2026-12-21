<div align="center">

# 🏠 Homelab

**Three little boxes that think they're a datacenter.**

Two HP mini PCs and a Raspberry Pi that run my dashboards, alerts, news digest and personal apps,<br>
survive a PC dying, and message me on Telegram when something breaks.

![Nodes](https://img.shields.io/badge/nodes-3-5aa7ff?style=flat-square)
![Proxmox](https://img.shields.io/badge/Proxmox%20VE-9.3-e57000?style=flat-square)
![Failover](https://img.shields.io/badge/failover-under%203%20min-4cc38a?style=flat-square)
![Alerts](https://img.shields.io/badge/alerts-38%20%E2%86%92%20Telegram-ee6f9b?style=flat-square)
![Open ports](https://img.shields.io/badge/open%20ports-0-4cc38a?style=flat-square)
[![Docs on GitBook](https://img.shields.io/badge/docs-GitBook-3884ff?style=flat-square&logo=gitbook&logoColor=white)](https://my-homelab.gitbook.io/wamae-docs/)

<img src="docs/images/homelab.jpg" alt="The homelab on a desk: two HP mini PCs stacked on a tray, with the TP-Link access point on top" width="100%">

<img src="docs/images/overview.svg" alt="Overview: phone and laptop reach the Raspberry Pi over Tailscale; node-02 runs the services, node-01 holds copies and takes over; alerts go to Telegram" width="100%">

[📚 **Documentation**](docs/README.md) · [📖 **GitBook**](https://my-homelab.gitbook.io/wamae-docs/) · [⚡ Power](docs/power.md) · [🚨 Alerts](docs/monitoring.md) · [🧰 Fix something](docs/operations.md) · [🗺️ Roadmap](docs/roadmap.md)

</div>

## ✨ What it can do

<table>
<tr>
<td width="33%" align="center">🛡️<br><b>Survive a dead PC</b><br>Services restart on the other one in under 3 minutes<br><a href="docs/high-availability.md">How</a></td>
<td width="33%" align="center">🔧<br><b>Heal itself</b><br>A stopped service is detected and restarted in about 2 minutes<br><a href="docs/monitoring.md">How</a></td>
<td width="33%" align="center">📣<br><b>Tell me what's wrong</b><br>38 alerts to Telegram, from power cuts to failing disks<br><a href="docs/monitoring.md">List</a></td>
</tr>
<tr>
<td width="33%" align="center">🔐<br><b>Be reached from anywhere</b><br>Over Tailscale with HTTPS, and no open ports<br><a href="docs/remote-access.md">How</a></td>
<td width="33%" align="center">⚡<br><b>Switch on from my phone</b><br>Both PCs wake, and everything answers in about 2 minutes<br><a href="docs/power.md">How</a></td>
<td width="33%" align="center">🚫<br><b>Block ads for the whole house</b><br>3.6 million ad, tracker and malware domains<br><a href="docs/services.md">How</a></td>
</tr>
</table>

## 👀 Take a look

<table>
<tr>
<td width="50%" align="center"><img src="docs/images/homepage.gif" alt="Homepage dashboard scrolling" width="100%"><br>🏡 <b>Homepage</b>: every service in one tab</td>
<td width="50%" align="center"><img src="docs/images/grafana.gif" alt="Grafana dashboard scrolling" width="100%"><br>📊 <b>Grafana</b>: how each machine is doing</td>
</tr>
<tr>
<td align="center"><img src="docs/images/prometheus.gif" alt="Prometheus targets and alert rules scrolling" width="100%"><br>🔥 <b>Prometheus</b>: the metrics behind the alerts</td>
<td align="center"><img src="docs/images/pihole.gif" alt="Pi-hole dashboard scrolling, private panels blurred" width="100%"><br>🚫 <b>Pi-hole</b>: DNS and ad blocking</td>
</tr>
</table>

Also running: 🗞️ an **[n8n news digest](docs/services.md)** to Telegram at 07:00 and 19:00, a 🔎 **[daily security check](docs/security.md)** at 08:00, and 🌱 some personal apps, plus a 📸 **[photo app](docs/photos.md)** with search and ✍️ **[DocuSeal](docs/services.md)** for signing documents. node-01 is also the 🗂️ **[NAS](docs/storage-and-backups.md)**, with a 💾 portable, encrypted backup drive. Changes go out through a 🏗️ **[deploy pipeline](docs/deploying.md)** built on OpenTofu.

## 🩹 When something breaks

```mermaid
graph LR
    A["💥 A service stops"] --> B["🔥 Prometheus<br/>notices"] --> C["🔧 Restarted<br/>automatically"] --> T["📱 Telegram"]
    D["💀 node-02 dies"] --> E["🗳️ node-01 + Pi<br/>agree it's gone"] --> F["🛡️ Services start<br/>on node-01"] --> T
```

## ⚡ Switch it on and off

From a phone or laptop: connect Tailscale, SSH to the Pi, then:

```bash
lab-power status   # what is on
lab-power full     # both PCs on
lab-power eco      # only the services PC
lab-power off      # only the Pi
```

## 🚧 Not there yet

No UPS yet, and the PCs don't restart by themselves after a power cut. What's next is on the [roadmap](docs/roadmap.md).

---

<div align="center">

[📝 Changelog](docs/changelog.md) · [🖥️ Hardware](docs/hardware.md)

Inspired by [khuedoan/homelab](https://github.com/khuedoan/homelab) and [awesome-selfhosted](https://github.com/awesome-selfhosted/awesome-selfhosted) 💙

*If something's broken, it's probably DNS.* 🌐

</div>
