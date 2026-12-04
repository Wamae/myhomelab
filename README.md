<div align="center">

# 🏠 myhomelab

**Three little boxes that think they're a datacenter.**

A 3-node cluster built from two HP mini PCs and a Raspberry Pi,
running my storage, monitoring, dev tooling and infrastructure automation. 🚀

<!-- Swap for a real photo of the rack/shelf — landscape looks best -->
<img src="https://placehold.co/1200x400/1a1b26/7aa2f7?text=%F0%9F%8F%A0+The+Rack+%E2%80%94+photo+coming+soon" alt="The homelab" width="100%">

[![Nodes](https://img.shields.io/badge/nodes-3-7aa2f7?style=flat-square)](#-hardware)
[![Quorum](https://img.shields.io/badge/quorum-raspberry%20pi-c53b53?style=flat-square)](#-node-3--the-raspberry-pi-)
[![IaC](https://img.shields.io/badge/IaC-OpenTofu-ffb86c?style=flat-square)](#%EF%B8%8F-opentofu--infrastructure-as-code)
[![Uptime](https://img.shields.io/badge/uptime-until%20I%20touch%20it-9ece6a?style=flat-square)](#-roadmap)

</div>

---

## 📖 Table of Contents

- [🌍 Introduction](#-introduction)
- [🧭 Architecture](#-architecture)
- [🖥️ Hardware](#️-hardware)
  - [🖥️ Mini PC Requirements](#️-mini-pc-requirements)
  - [🍓 Raspberry Pi Requirements](#-raspberry-pi-requirements)
- [🧱 The Nodes](#-the-nodes)
- [🚀 Services](#-services)
  - [🏡 Homepage](#-homepage--the-front-door)
  - [📊 Grafana](#-grafana--the-pretty-graphs)
  - [🔥 Prometheus](#-prometheus--the-nosy-neighbour)
  - [🚫 Pi-hole](#-pi-hole--the-ad-shredder)
  - [🗞️ n8n](#️-n8n--the-news-digest)
  - [💾 TrueNAS](#-truenas--the-vault)
  - [🏗️ OpenTofu](#️-opentofu--infrastructure-as-code)
- [🛡️ High availability](#️-high-availability)
- [🔐 Remote access (Tailscale)](#-remote-access-tailscale)
- [🗄️ Storage & SMB](#️-storage--smb)
- [🛟 Backup Strategy](#-backup-strategy)
- [🧰 Day-2 Operations](#-day-2-operations)
- [⚡ Turning the lab on and off](#-turning-the-lab-on-and-off)
- [📝 Changelog](#-changelog)
- [🗺️ Roadmap](#️-roadmap)
- [🙏 Acknowledgements](#-acknowledgements)

---

---

## 🌍 Introduction

This repo documents my homelab: what runs where, why it's built this way, and
how to put it back together when I inevitably break something at 1am. 🌙

The design goals, in order:

| # | Goal | Why |
| :-: | --- | --- |
| 1️⃣ | **Own my data** | No monthly bill, no surprise ToS change. |
| 2️⃣ | **Survive one node dying** | Three nodes means real quorum, not vibes. |
| 3️⃣ | **Everything reproducible** | If it isn't in code, it doesn't exist. |
| 4️⃣ | **Backups that actually restore** | An untested backup is a rumour. 👻 |
| 5️⃣ | **Learn in public** | This is my lab *and* my playground. |

> [!NOTE]
> This is a **home** lab. It's allowed to be a little chaotic. But it should be
> *documented* chaos.

---

## 🧭 Architecture

Two workhorses and a tiebreaker. The Pi holds no workloads — it exists purely so
the cluster can vote and stay alive when one of the minis goes down. 🗳️

```mermaid
graph TD
    subgraph LAN["🏠 Home LAN"]
        R["🌐 Router / DHCP + DNS"]
    end

    subgraph CLUSTER["🧊 3-Node Cluster"]
        N1["🖥️ node-01 — HP Mini<br/>💾 NAS + SMB<br/>Bulk storage"]
        N2["🖥️ node-02 — HP Mini<br/>🚀 Service host<br/>Homepage · Grafana · Prometheus<br/>TrueNAS · OpenTofu"]
        N3["🍓 node-03 — Raspberry Pi<br/>🗳️ Quorum / witness<br/>🚫 Pi-hole — LAN-wide DNS"]
    end

    subgraph BACKUP["🛟 Backup Targets"]
        B1["📦 Local backup pool"]
        B2["☁️ Offsite copy<br/>(the backup's backup)"]
    end

    R --> N1
    R --> N2
    R --> N3
    R -.->|"DHCP hands out node-03 as DNS"| N3

    N1 <-->|"cluster heartbeat"| N2
    N2 <-->|"cluster heartbeat"| N3
    N3 <-->|"cluster heartbeat"| N1

    N2 -->|"SMB mounts"| N1
    N1 --> B1
    B1 --> B2
```

<!-- Optional: replace with a real network diagram export -->
<img src="https://placehold.co/1200x400/1a1b26/9ece6a?text=%F0%9F%A7%AD+Network+Topology+Diagram" alt="Network topology" width="100%">

### 🌐 Network Map

Fill this in once addressing is final — future you will thank present you. 🙏

| Node | Hostname | IP | Role | Notes |
| --- | --- | --- | --- | --- |
| 🖥️ Mini #1 | `node-01.home.arpa` | `192.168.X.X` | NAS / SMB | Proxmox cluster `homebase`, node ID 1 |
| 🖥️ Mini #2 | `node-02.home.arpa` | `192.168.X.X` | Services | Proxmox cluster `homebase`, node ID 2 |
| 🍓 Pi | `node-03` | `192.168.X.X` | Quorum + DNS 🚫 | QDevice (corosync-qnetd). OS hostname still `raspberrypi`; `node-03` is the name in the nodes' hosts files |
| 🏡 CT 100 | `homepage` | `192.168.X.X` | Homepage | LXC on `node-02`, Docker inside |
| 📊 CT 101 | `monitoring` | `192.168.X.X` | Prometheus + Grafana | LXC on `node-02`, Docker inside |
| 🗞️ CT 102 | `n8n` | `192.168.X.X` | n8n news digest | LXC on `node-02`, Docker inside |
| 🪄 VIP | `lab.home` | `10.0.0.x` | Floating IP | _TBD_ |

---

## 🖥️ Hardware

### 🖥️ Mini PC Requirements

Both Proxmox nodes are the same machine: an **HP ProDesk 600 G3 Desktop Mini**.

| Spec | Minimum | What I actually run | Notes |
| --- | --- | --- | --- |
| 🧩 Model | _TBD_ | HP ProDesk 600 G3 DM (x2) | Identical on both nodes |
| 🧠 CPU | 4 cores | Intel Core i5-6500T, 4 cores, up to 3.1 GHz | 35 W class, 6th gen |
| 🎛️ RAM | 8 GB | 8 GB (7.6 GiB usable) | Tight. Supports up to 32 GB DDR4 SODIMM |
| 💽 Boot disk | _TBD_ | 500 GB 2.5" HDD (spinning), LVM: 96 GB root, 8 GB swap, ~338 GB LVM-thin | Proxmox VE 9.2 on kernel 7.0 |
| 🗄️ Data disks | _TBD_ | None, single disk per node | ZFS pool `tank` (338 GB) on an LVM volume in place of the stock LVM-thin pool. Storage `local-zfs` |
| 🎮 GPU | _none needed_ | Intel HD Graphics 530 (integrated) | No discrete GPU, CPU-only rendering |
| 🔌 NIC | Wired gigabit | Onboard Intel (e1000e driver), gigabit capable | Currently links at only 100 Mb/s, check cable and switch port |
| ⚡ Power draw | _TBD_ | _TBD_ | |
| 🖧 BIOS / IPMI | Wake-on-LAN | Wake-on-LAN (magic packet) enabled in the OS | Wake from full power-off not yet tested. Intel AMT/vPro deliberately not used |

<details>
<summary>💡 Things worth checking before you buy 🛒</summary>

- Does the chassis physically fit the drives you want? 📏
- Is there a second M.2 or SATA slot for a mirror? 🪞
- Can it do **wake-on-LAN** and **auto power-on after outage**? 🔌
- How loud is the fan at 60% load, at 2am, in a bedroom? 🤫

</details>

### 🍓 Raspberry Pi Requirements

| Spec | Requirement | Mine | Notes |
| --- | --- | --- | --- |
| 🍓 Model | Pi 4 or newer | Raspberry Pi 5 Model B, Rev 1.0 | |
| 🧠 CPU | 4 cores | Broadcom BCM2712, 4 cores, 2.4 GHz | aarch64 |
| 🎛️ RAM | 4 GB | 8 GB | Plenty for Tailscale, Pi-hole and the quorum vote |
| 💾 Storage | Reliable, not a worn SD | 64 GB microSD, ext4 | SD cards die, consider USB SSD 💀 |
| 🔌 Power health | No undervoltage | 5.16 V, no throttling recorded | Checked with `vcgencmd` |
| 💿 OS | Current Debian | Debian GNU/Linux 13 (trixie), kernel 6.18 (rpt-rpi-2712) | |
| 🔌 PSU | Official 27 W | _TBD_ | Undervoltage = mystery reboots ⚡ |
| ❄️ Cooling | Active or good passive | _TBD_ | |
| 🖧 Network | Wired only | Wired gigabit (eth0) | Wired only for quorum 🔗 |

> [!TIP]
> The quorum node's only job is to **be reachable**. Give it wired ethernet, a
> good PSU, and boring hardware. Boring is a feature. 😴

---

## 🧱 The Nodes

### 🖥️ Node 1 — The NAS 💾

The storage brain. Owns the disks, serves the shares, and pretends it's a
proper filer.

- 🗄️ Hosts the bulk storage pool
- 📡 Exposes shares over **SMB** to the rest of the house
- 🧊 Backup source of truth for everything else

> 📝 **Reserved** — pool layout, dataset list and share permissions.

### 🖥️ Node 2 — The Workhorse 🚀

Where the fun lives. Every service below runs here.

- 🏡 Homepage · 📊 Grafana · 🔥 Prometheus · 💾 TrueNAS · 🏗️ OpenTofu
- 📂 Mounts SMB shares from Node 1 for persistent data
- 🔁 Workloads can be rescheduled if the node misbehaves

> 📝 **Reserved** — runtime, storage classes and resource limits.

### 🍓 Node 3 — The Raspberry Pi 🗳️

The tiebreaker *and* the doorman. Small, quiet, and doing more work than its
size suggests.

- 🗳️ Provides **quorum** so 2-node splits don't deadlock the cluster
- 🚫 Runs **Pi-hole** as the DNS resolver + ad blocker for the whole house
- 🪶 Deliberately kept light — quorum and DNS, nothing heavy
- 🔋 Sips power, stays online, keeps the peace ☮️

> [!IMPORTANT]
> This little board decides both **cluster quorum** and **whether the internet
> works**. Treat its uptime as sacred. 🙏

**Cluster and quorum** (set up 2026-10-22)

- Cluster `homebase`: `node-01` and `node-02` (one vote each) plus the Pi as QDevice (one vote).
  3 votes expected, 2 needed, so either PC can go down and the cluster stays quorate.
- Check it with `pvecm status` on either node: look for `Flags: Quorate Qdevice`.
- The Pi runs `corosync-qnetd`; both nodes run `corosync-qdevice`. node-01's root key is
  authorized for root on the Pi, which `pvecm qdevice` needs to manage the device.

**Storage on each Proxmox node**

- Stock install was ext4 on LVM with an empty LVM-thin pool. That pool was replaced by an LVM
  volume `pve/zfsdata` holding ZFS pool `tank` (lz4, ashift 12), so storage replication works.
- ZFS ARC capped at 1 GiB (`/etc/modprobe.d/zfs.conf`) to leave RAM for guests.
- A systemd drop-in (`lvm-first.conf` on `zfs-import-cache` and `zfs-import-scan`) activates
  `pve/zfsdata` before ZFS imports the pool at boot. Verified with a reboot.

**SSH access**

- On Proxmox, root's `authorized_keys` is shared by the whole cluster. Per-device admin keys
  live in a node-local `/root/.ssh/authorized_keys.local`, enabled by
  `/etc/ssh/sshd_config.d/10-local-keys.conf`, so one key opens one node only.

> 📝 **Reserved** — Pi-hole host setup.

---

## 🚀 Services

Everything below runs on **Node 2** unless stated otherwise.

| Service | What it does | Emoji vibe |
| --- | --- | :-: |
| [Homepage](#-homepage--the-front-door) | Landing page for the whole lab | 🏡 |
| [Grafana](#-grafana--the-pretty-graphs) | Dashboards for node resources | 📊 |
| [Prometheus](#-prometheus--the-nosy-neighbour) | Metrics scraping + alerting | 🔥 |
| [Pi-hole](#-pi-hole--the-ad-shredder) | LAN-wide DNS + ad blocking 🍓 `node-03` | 🚫 |
| [n8n](#️-n8n--the-news-digest) | Morning and evening news digest to Telegram | 🗞️ |
| [TrueNAS](#-truenas--the-vault) | Volume management + backups | 💾 |
| [OpenTofu](#️-opentofu--infrastructure-as-code) | Infrastructure as Code | 🏗️ |

---

### 🏡 Homepage — the front door

<img src="docs/images/homepage.gif" alt="Scrolling through the Homepage dashboard: cluster, monitoring, network and docs" width="100%">

The single bookmark that rules them all. One tab, every service, live status
widgets, and no more "what port was that on again?" 🤔

**Why it's here**

- 🔗 One landing page for every service in the lab
- 🚦 At-a-glance health so I notice breakage before it notices me
- 🔍 Quick search + bookmarks for the things I open daily

| Detail | Value |
| --- | --- |
| 🌐 URL | `https://homelab-pi.<tailnet>.ts.net` (Tailscale, Let's Encrypt) · `http://192.168.X.X:3000` (home) |
| 🖥️ Node | `node-02`, LXC `100` (`homepage`, unprivileged Debian 13, 1 vCPU, 512 MB, 8 GB on `local-zfs`) |
| 📦 Deployment | Docker Compose in the LXC, image `ghcr.io/gethomepage/homepage:v2.8.0` (pinned), `/opt/homepage` |
| 💾 Persistent data | None beyond config; config lives in this repo at [`services/homepage/`](services/homepage/) |
| 🔐 Secrets | Real IPs and the Proxmox token are in `/opt/homepage/.env` only (template: `.env.example`) |

- **Widgets:** Proxmox status for `node-01` and `node-02` through a **read-only** API token
  (`homepage@pve!dashboard`, role `PVEAuditor`); Pi-hole link with a site monitor.
- **No secrets in git:** the YAML uses `{{HOMEPAGE_VAR_*}}` placeholders that Homepage fills in from
  `.env` at start-up.
- **Deploy a config change:** copy `services/homepage/config/` to `/opt/homepage/config/` in the
  container; Homepage reloads it automatically.

> 📝 **Reserved for Homepage** — Pi-hole stats widget (needs a Pi-hole app password), a friendly
> hostname via Pi-hole local DNS, and tiles for Grafana, Prometheus and TrueNAS as they arrive.

---

### 📊 Grafana — the pretty graphs

<img src="docs/images/grafana.gif" alt="Scrolling through the Grafana Node Exporter Full dashboard for node-01" width="100%">

Where numbers become pictures. 🎨 Every node's CPU, memory, disk and network
lands here so I can tell the difference between "it's slow" and "it's *actually*
slow".

**Why it's here**

- 📈 Node-level resource dashboards for all three machines
- 🌡️ Temperature and power trends (the Pi runs hot in summer ☀️)
- 🧾 Historical context — "was it always like this?" 🕰️
- 🖼️ Single pane of glass, embedded straight into Homepage

| Detail | Value |
| --- | --- |
| 🌐 URL | `https://homelab-pi.<tailnet>.ts.net:8443` (Tailscale) · `http://192.168.X.X:3000` (home); user `admin`, password in the password manager |
| 🖥️ Node | `node-02`, LXC `101` (`monitoring`, shared with Prometheus) |
| 📦 Deployment | Docker Compose, image `grafana/grafana:13.3.2` (pinned), [`services/monitoring/`](services/monitoring/) |
| 🔌 Data sources | Prometheus (provisioned, uid `prometheus`) |
| 📊 Key dashboards | *Node Exporter Full* (grafana.com 1860) and *Proxmox via Prometheus* (10347), folder **Homelab** |
| 🙊 Telemetry | Off: usage reporting, update checks, news feed and feedback links disabled |

Data source and dashboards are provisioned from files in the repo, so a rebuilt container comes
back with the same dashboards. Sign-up and anonymous access are disabled.

> 📝 **Reserved for Grafana** — notification channels, a viewer account for the Homepage widget.

---

### 🔥 Prometheus — the nosy neighbour

<img src="docs/images/prometheus.gif" alt="Scrolling through Prometheus target health and alert rules" width="100%">

Scrapes everything, forgets nothing, and shouts when something's wrong. 📣
Grafana gets the credit; Prometheus does the work.

**Why it's here**

- 🎯 Scrapes node exporters across all three nodes
- ⏰ Time-series storage backing every Grafana panel
- 🚨 Alert rules for disk pressure, node down, memory creep and cert expiry
- 📬 Alertmanager routing so I hear about it *before* the family does 😅

| Detail | Value |
| --- | --- |
| 🌐 URL | `http://192.168.X.X:9090` |
| 🖥️ Node | `node-02`, LXC `101` (`monitoring`: unprivileged Debian 13, 2 vCPU, 1.5 GB, 20 GB on `local-zfs`) |
| 📦 Deployment | Docker Compose, `prom/prometheus:v3.16.0` + `prompve/prometheus-pve-exporter:3.12.0` |
| 🎯 Scrape targets | `node_exporter` (Debian package) on `node-01`, `node-02`, `node-03`; Proxmox API via pve-exporter |
| 🔐 Proxmox access | Read-only token `prometheus@pve!exporter` (role `PVEAuditor`), secret only in the container's `.env` |
| ⏳ Retention | 30 days or 8 GB, whichever comes first; scrape every 30 s |
| 📬 Alert routing | Alertmanager `v0.35.1` → Telegram bot, plus the remediator for self-healing alerts |
| 🔭 Probes | blackbox_exporter `v0.29.1`: SSH reachability of every device, Pi-hole DNS answers, container web endpoints |

#### 🚨 Alerting and self-healing

```
Prometheus rules ──► Alertmanager ─┬─► Telegram (every alert, firing and resolved)
                                   └─► remediator ── SSH, forced command ──► whitelisted restart
```

| Alert | Fires when | What happens |
| --- | --- | --- |
| `ServiceDown` | `pihole-FTL` or `tailscaled` not active for 1 min | 🔧 auto-restart on the Pi |
| `NodeExporterDown` | a host's `node_exporter` silent for 3 min | 🔧 auto-restart on that host |
| `ContainerDown` | Homepage, Grafana or n8n web endpoint failing for 1 min | 🔧 `docker restart` of that container |
| `PveExporterDown` | Proxmox metrics missing from **both** nodes for 2 min | 🔧 `docker restart pve-exporter` |
| `HostUnreachable` | a device doesn't answer on SSH for 2 min | notify (suppresses the service alerts for that host) |
| `ProxmoxNodeOffline`, `PiholeDnsFailing`, `ZfsPoolNotOnline` | as named | notify |
| `DiskSpaceLow` / `DiskSpaceCritical` | under 15 % / 5 % free | notify (no automatic clean-up, owner decision) |
| `MemoryLow`, `HighTemperature` | under 10 % free / over 80 °C | notify |

**Guard rails.** The remediator (a small Python service with no published port) may only run the
restarts listed in `remediator.py`, at most 3 per target per hour. Its SSH key is locked on every
host to the forced command `/usr/local/sbin/lab-remediate` and to the monitoring container's
address, and that script only accepts names from the host's `/etc/lab-remediate.conf`
(templates in [`services/monitoring/remediator/hosts/`](services/monitoring/remediator/hosts/)).
Every attempt is logged with `logger -t lab-remediate` on the target host:
`journalctl -t lab-remediate`.

**Telegram.** The bot token lives only in `/opt/monitoring/secrets/telegram_token` (mode 400) and
the chat ID in `.env`; `alertmanager/alertmanager.yml.tmpl` becomes `alertmanager.yml` on deploy
with the chat ID filled in.

**Watchdogs.** The Pi's hardware watchdog is on (`RuntimeWatchdogSec=1min`, Raspberry Pi OS
default), so a hung Pi reboots itself. Docker restart policies bring back crashed containers. The
Proxmox nodes' watchdog (`watchdog-mux`) arms when HA resources exist (M2).

> 📝 **Reserved for Prometheus** — recording rules and an off-box "dead man's switch" for when the
> monitoring container itself is down.

---

### 🚫 Pi-hole — the ad shredder

<img src="docs/images/pihole.gif" alt="Scrolling through the Pi-hole dashboard, with client and domain panels blurred" width="100%">

The one service that lives on the **Raspberry Pi** 🍓. Network-wide DNS
filtering, so every device on the LAN gets ad and tracker blocking for free —
no client software, no per-device config, no arguing with anyone about
installing a browser extension. 🧼

**Why it's here**

- 🛡️ Blocks ads, trackers and malware domains for the *entire* house
- 📺 Covers devices that can't run a blocker — TVs, phones, IoT gadgets
- 🏷️ Local DNS records, so it's `grafana.home` instead of `10.0.0.x:3000`
- 👀 Query logs that are *very* good at exposing chatty devices
- 🪶 Tiny footprint — exactly what the quorum node can afford to spare

> [!WARNING]
> Pi-hole is a **single point of failure for the whole house**. If the Pi goes
> down, everything loses DNS and the family notices in roughly 40 seconds. ⏱️
> Hand out a secondary resolver via DHCP, or run a second instance — see the
> [Roadmap](#️-roadmap).

| Detail | Value |
| --- | --- |
| 🌐 URL | `https://homelab-pi.<tailnet>.ts.net:9443/admin/` (Tailscale) · `http://192.168.X.X/admin` (home) |
| 🍓 Node | `node-03` (the Pi) |
| 🔀 Upstream DNS | Cloudflare (`1.1.1.1`, `1.0.0.1`, IPv4 and IPv6) |
| 🚦 Blocklists | 62 enabled blocklists, about 3.6 million unique domains |
| 🏷️ Local DNS records | _TBD_ |
| 📦 Deployment | Native install (Pi-hole v6), not a container |
| 🏠 DHCP | Pi-hole is the LAN's DHCP server (gateway `192.168.X.X`) |

**Blocklist clean-up (2026-10-23).** In Pi-hole v6 every list is either *block* or *allow*, and allow wins.
42 blocklists had been added as *allow*, which unblocked about 1.37 million ad, tracker, phishing and
malware domains. They are now disabled (39 were duplicates of existing blocklists, 3 were broken
entries); the one without a twin was switched to *block*. The Kowabit list was disabled because it
blocks `youtube.com` and `bbc.co.uk`. Nothing was deleted, every changed list carries a `[claude …]`
comment, and the database before the change is saved on the Pi as `gravity.db.claude-bak-*`.

> [!TIP]
> When adding a list in the Pi-hole web UI, use **Lists → Add blocklist**. Adding it on the allow side
> turns an ad list into an "unblock these ads" list.

> 📝 **Reserved for Pi-hole** — whitelist exceptions, local DNS/CNAME records, shrinking the DHCP range
> so it excludes the static node addresses, and the failover plan.

---

### 🗞️ n8n — the news digest

One job only: twice a day, collect the headlines I care about and send them to Telegram. 📬

```
⏰ 07:00 / 19:00 ─► Collect news (RSS) ─► Football scores ─► Build digest ─► Telegram bot
   ▶ Run now ──────┘                   (football-data.org)
```

| Section | Sources |
| --- | --- |
| 💰 Finance — Global | BBC Business, CNBC |
| 🇰🇪 Finance — Kenya | Business Daily, Google News (economy, NSE, shilling, CBK, Treasury) |
| 🤖 AI | TechCrunch AI, The Verge AI |
| ⚽ Scores | Premier League and Champions League results, live games and fixtures (football-data.org, free key) |
| ⚽ Premier League · UEFA · 🇰🇪 Kenyan Premier League | Google News (the free score API does not cover the KPL) |
| 🏎️ Formula 1 | formula1.com, BBC F1 |

Each section has the newest 5 headlines from the last 13 hours. Duplicates removed,
**headlines and links only** (no AI summaries: n8n never calls an outside AI service).

| Detail | Value |
| --- | --- |
| 🌐 URL | `https://homelab-pi.<tailnet>.ts.net:5678` (Tailscale) · `http://192.168.X.X:5678` (home); owner account in the password manager |
| 🖥️ Node | `node-02`, LXC `102` (`n8n`: unprivileged Debian 13, 2 vCPU, 1 GB, 10 GB on `local-zfs`), replicated to `node-01` |
| 📦 Deployment | Docker Compose, `n8nio/n8n:2.49.9` (pinned), [`services/n8n/`](services/n8n/) |
| 🧾 Workflow | [`services/n8n/workflows/news-digest.json`](services/n8n/workflows/news-digest.json); the Telegram chat ID is filled in on deploy |
| 🔐 Secrets | Telegram bot token and football-data.org key are n8n credentials, encrypted with `N8N_ENCRYPTION_KEY` (only in the container's `.env`) |
| 🙊 Telemetry | Off: diagnostics, version checks, templates and personalisation disabled |
| 🩺 Monitoring | Health probe on `/healthz`; a failing n8n container is restarted by the remediator |

> 📝 **Reserved for n8n** — AI summaries of the headlines (later, once it is decided where the AI runs).

---

### 💾 TrueNAS — the vault

<img src="https://placehold.co/1200x400/1a1b26/bb9af7?text=%F0%9F%92%BE+TrueNAS+Storage+Pools" alt="TrueNAS storage pools" width="100%">

Volume management and the beating heart of the backup story. Snapshots,
scrubs, and the smug feeling of knowing my data is checksummed. 🧊

**Why it's here**

- 🧱 Volume and dataset management
- 📸 Scheduled snapshots with sane retention
- 🔁 Replication to the second backup target
- 🩺 Scrubs + SMART checks so bit rot doesn't win 🦠

> [!IMPORTANT]
> **My backup has a backup.** 🪆 TrueNAS is the primary backup target — it is
> *not* the last copy. See [Backup Strategy](#-backup-strategy).

| Detail | Value |
| --- | --- |
| 🌐 URL | _TBD_ |
| 🖥️ Node | `node-02` |
| 🗄️ Pools | _TBD_ |
| 📸 Snapshot schedule | _TBD_ |
| 🔁 Replication target | _TBD_ |

> 📝 **Reserved for TrueNAS** — pool topology, dataset tree, snapshot/retention
> policy and replication tasks.

---

### 🏗️ OpenTofu — Infrastructure as Code

<img src="https://placehold.co/1200x400/1a1b26/73daca?text=%F0%9F%8F%97%EF%B8%8F+OpenTofu+Plan+%26+Apply" alt="OpenTofu plan and apply" width="100%">

If it isn't in code, it doesn't exist. 📜 OpenTofu describes the lab so that a
rebuild is a `tofu apply`, not an archaeology expedition. 🏺

**Why it's here**

- 🧾 Declarative definition of VMs, networks, DNS and service config
- 🔍 `plan` before `apply` — no more mystery changes 🕵️
- ♻️ Rebuild a node from scratch without guesswork
- 🆓 Truly open source, community-governed fork of Terraform

```bash
tofu init      # 📥 pull providers
tofu plan      # 🔍 what's about to change?
tofu apply     # 🚀 make it so
```

| Detail | Value |
| --- | --- |
| 📁 Code location | _TBD_ |
| 🗃️ State backend | _TBD_ |
| 🔌 Providers | _TBD_ |
| 🔐 Secrets handling | _TBD_ |

> 📝 **Reserved for OpenTofu** — module layout, state backend + locking,
> provider versions and the secrets strategy.

---

## 🛡️ High availability

Homepage (CT 100), monitoring (CT 101) and n8n (CT 102) are **HA resources**: if `node-02` goes off or
dies, Proxmox starts them on `node-01` by itself, and moves them back when `node-02` returns.

```
node-02 runs CT 100/101/102 ──(ZFS copy every 10 min)──► node-01 holds the copies
        │ planned shutdown: containers move first (final copy, no data lost)
        │ crash: cluster (node-01 + Pi = 2 of 3 votes) declares node-02 dead after ~2 min,
        ▼        HA starts the containers on node-01 from the last copy
node-01 runs them ── node-02 back ──► they move home to node-02 (preferred node)
```

| Setting | Value |
| --- | --- |
| HA resources | `ct:100`, `ct:101`, `ct:102`, `ct:103` (Personal apps), state `started`, 1 restart and 1 relocation attempt |
| Preferred node | Rule `prefer-node-02`: node-02 (priority 2), node-01 standby (priority 1), not strict |
| Shutdown policy | `migrate`: a planned shutdown of node-02 moves the containers to node-01 if it is on |
| Replication | Every 10 minutes, ~4–5 s per copy (only changes); direction follows the containers |
| Fencing | Each node's watchdog is armed: a node that loses quorum reboots itself, so a container never runs twice |

**Drills (2026-12-04)**

| Test | Result |
| --- | --- |
| Planned: `lab-power shutdown node-02` | Containers on node-01 and answering after **~56 s**, no data lost |
| Crash: node-02 powered off with no shutdown | Containers started on node-01 at +147 s, all services answering at **+167 s** (target under 5 min); Telegram alerts for node-02 delivered from node-01 |
| Return: node-02 woken | Containers moved back to node-02 automatically |

**Trade-offs and rules**

- After a **crash**, containers start from the last copy: up to **10 minutes** of recent changes (graphs, n8n
  run history) can be missing. Planned moves lose nothing.
- A crash copy is taken mid-write, so an app's internal database can come up inconsistent. In the drill,
  containerd's metadata file in the n8n container was corrupt and Docker would not start; fix below.
- **Eco mode + Pi down = node-02 reboots.** With node-01 off, node-02 needs the Pi's vote. If the Pi goes
  down too, node-02 loses quorum and the watchdog reboots it. In Eco, don't reboot the Pi; switch to Full first.

**Commands** (on either node, as root)

```bash
ha-manager status                              # where each container runs, quorum, fencing
ha-manager crm-command migrate ct:101 node-01  # move by hand: Proxmox 9.2 refuses this while the CT is in
                                               # prefer-node-02; drop it from the rule first, re-add after
                                               # (it then moves home to node-02 by itself)
ha-manager rules list                          # the node-02 preference
pvesr status                                   # replication jobs, last copy, failures
```

<details>
<summary>🧯 Runbook: Docker won't start in a container after a crash failover</summary>

Symptom: the service doesn't answer, `systemctl is-active docker containerd` inside the container shows
`activating`, and `journalctl -u containerd` shows `panic: freepages: failed to get all reachable pages`.
containerd's small metadata file was caught mid-write; it holds only runtime bookkeeping (app data lives in
Docker volumes) and is rebuilt on start:

```bash
pct exec <ctid> -- sh -c 'systemctl stop docker docker.socket containerd
  D=/var/lib/containerd/io.containerd.metadata.v1.bolt; mv $D/meta.db $D/meta.db.corrupt-$(date +%F)
  systemctl start containerd docker; cd /opt/<service> && docker compose up -d'
```

</details>

---

## 🔐 Remote access (Tailscale)

My ISP puts the line behind **CGNAT**, so nothing on the internet can connect *in* to the house and a
plain WireGuard port-forward never receives a packet (tested 2026-12-04). **Tailscale** works anyway:
every device connects *out*, and Tailscale's coordination service introduces them. Traffic is
end-to-end encrypted (WireGuard underneath); Tailscale only sees device names, keys and addresses.

```
📱 phone / 💻 laptop ──(Tailscale, WireGuard-encrypted)──► 🍓 homelab-pi ──► 🏠 192.168.X.X/24
                        direct, or via a Tailscale relay               (subnet router: PCs, containers, Pi-hole)
```

| Detail | Value |
| --- | --- |
| 🍓 Node | The Pi (`homelab-pi`), so remote access works even when both PCs are off |
| 🔀 Subnet router | Advertises the home LAN `192.168.X.X/24` (route approved in the admin console) |
| 🚫 DNS | Tailnet DNS points at Pi-hole (override on), so ad blocking works away from home |
| 🔑 Key expiry | Disabled for `homelab-pi`, so it never silently logs out |
| 🙊 Logging | `tailscaled` runs with `--no-logs-no-support` (no diagnostic logs to Tailscale) |
| 🚪 Open ports | **None.** No port mapping on the router (removed 2026-12-04) and the line is behind CGNAT; nothing inbound reaches the house |
| 👤 Account | One tailnet (GitHub sign-in); the free Personal plan |
| 🩺 Self-healing | If `tailscaled` stops, the remediator restarts it (see Alerting) |

### 🔒 HTTPS for every service (Let's Encrypt via Tailscale)

`tailscale serve` on the Pi publishes each service on the Pi's tailnet name with a **real Let's Encrypt
certificate**, renewed automatically, reachable **only from devices on the tailnet**:

| Address (`homelab-pi.<tailnet>.ts.net`) | Service |
| --- | --- |
| `https://homelab-pi.<tailnet>.ts.net` | 🏡 Homepage |
| `…:8443` | 📊 Grafana |
| `…:5678` | 🗞️ n8n |
| `…:9443/admin/` | 🚫 Pi-hole |
| `…:8006` · `…:8007` | 🖥️ Proxmox `node-01` · `node-02` (no certificate warning any more) |

> [!NOTE]
> Certificate names are published in Let's Encrypt's public Certificate Transparency logs, so the tailnet
> name and `homelab-pi` are public. Addresses, services and traffic are not. At home the plain
> `http://192.168.X.X…` addresses keep working.

<details>
<summary>➕ Adding a device · 🧰 changing what is served</summary>

- **New phone or laptop:** install the Tailscale app and sign in with the same GitHub account. That is all:
  routes and DNS come from the admin console.
- **See what is served:** `sudo tailscale serve status` on the Pi.
- **Add a service:** `sudo tailscale serve --bg --https=<port> http://<lan-address>:<port>`
  (use `https+insecure://…` for backends with a self-signed certificate, like Proxmox).
- **Remove one:** `sudo tailscale serve --https=<port> off`.
- Pi-hole's own web server listens on port 80 only, so port 443 on the Pi is free for Homepage.

</details>

---

## 🗄️ Storage & SMB

Node 1 is the NAS. It serves the household over **SMB** and backs the services
on Node 2. 📡

| Share | Path | Purpose | Access |
| --- | --- | --- | --- |
| `media` | _TBD_ | Movies, music, photos 🎬 | _TBD_ |
| `backups` | _TBD_ | Machine + service backups 🛟 | _TBD_ |
| `docs` | _TBD_ | Documents and scans 📄 | _TBD_ |
| `apps` | _TBD_ | Service persistent data 📦 | _TBD_ |

<details>
<summary>🍎 Mounting the share on macOS</summary>

```bash
# Finder: Cmd+K → smb://node-01/media
# Or from the terminal:
mkdir -p ~/mnt/media
mount_smbfs //user@node-01/media ~/mnt/media
```

</details>

<details>
<summary>🐧 Mounting the share on Linux</summary>

```bash
sudo mount -t cifs //node-01/media /mnt/media \
  -o credentials=/etc/samba/creds,uid=$(id -u),gid=$(id -g)
```

</details>

> 📝 **Reserved** — share ACLs, user/group mapping and SMB tuning.

---

## 🛟 Backup Strategy

> *"My backup has a backup."* 🪆 — the whole point.

```
📂 Live data  ──▶  💾 TrueNAS snapshots  ──▶  📦 Second copy  ──▶  ☁️ Offsite
   (Node 1/2)        (primary backup)         (backup's backup)     (the "house
                                                                     burns down"
                                                                     copy 🔥)
```

The classic **3-2-1** rule, in plain English:

| Rule | What it means here | Status |
| :-: | --- | :-: |
| **3** | Three copies of the data | ✅ |
| **2** | On two different media/devices | ✅ |
| **1** | One copy offsite | 🚧 _TBD_ |

**Restore drills** 🧪 — a backup is only real once you've restored from it.

- [ ] Restore a single file from a snapshot 📄
- [ ] Restore a full dataset 🗄️
- [ ] Rebuild a service from backup on a clean node ♻️
- [ ] Time the whole thing and write down the number ⏱️

> 📝 **Reserved** — retention policy, encryption, offsite target and the
> restore runbook.

---

## 🧰 Day-2 Operations

The stuff you only remember you needed at the worst possible time. 😬

| Situation | Playbook |
| --- | --- |
| 🔌 A node went down | Check quorum first, then power/network, then logs |
| 🚫 "The internet is down" | Check the Pi — it's Pi-hole/DNS more often than not |
| 🚨 Alert fired | Grafana → Prometheus → node logs, in that order |
| 💽 Disk filling up | Snapshots are usually the culprit 📸 |
| 🔄 Planned maintenance | Drain the node, patch, reboot, verify quorum ✅ (`lab-power status`) |
| 🧨 Total rebuild | `tofu apply`, restore from TrueNAS, cry a little 😭 |
| ⚡ Switch the PCs on or off | SSH to the Pi, then `lab-power …` (see [Turning the lab on and off](#-turning-the-lab-on-and-off)) |

> 📝 **Reserved** — log locations and escalation notes.

---

## ⚡ Turning the lab on and off

The Pi (`node-03`) is **always on**. It switches the two PCs on with Wake-on-LAN and off with a graceful
shutdown, using one command: **`lab-power`**. You can run it from anywhere.

### 🚀 Quick start

| Where you are | Steps |
| --- | --- |
| 📱 **Phone, away from home** | 1. Open the Tailscale app → **Connected**. 2. Open an SSH app (Termux, JuiceSSH) → connect to `<user>@192.168.X.X` (the Pi). 3. Run a command below. |
| 💻 **Laptop, away from home** | 1. Tailscale connected. 2. `ssh <user>@192.168.X.X`. 3. Run a command below. |
| 🏠 **At home** | `ssh <user>@192.168.X.X` (no Tailscale needed), then run a command below. |

```bash
lab-power status    # what is on right now
lab-power full      # switch everything on
lab-power eco       # services node only (saves power)
lab-power off       # only the Pi stays on
```

### 📋 All commands

| Command | What it does | Typical time |
| --- | --- | --- |
| `lab-power status` | Each PC: on or off, uptime, quorum, running containers | instant |
| `lab-power full` | **Full** mode: both PCs on | about 2 min until every service answers |
| `lab-power eco` | **Eco** mode: `node-02` on, `node-01` off | about 30 s to switch `node-01` off |
| `lab-power off` | **Off** mode: both PCs off, only the Pi stays on | about 30 s per PC |
| `lab-power wake node-01` · `node-02` · `all` | Wake one or both PCs and wait until they answer | 35–50 s per PC |
| `lab-power shutdown node-01` · `node-02` · `all` | Graceful shutdown; with HA, containers on node-02 **move to node-01** if it is on, otherwise they stop cleanly | about 30 s per PC |

`lab-power` asks for your password once (it runs with `sudo`). It waits and reports each step, for example:

```text
$ lab-power full
11:58:54  node-02: already on
11:58:55  node-01: sending Wake-on-LAN
11:59:39  node-01: on and answering after 43 s
11:59:39  mode full: done
```

### 🔋 What runs in each mode

| Service | Full | Eco | Off |
| --- | :-: | :-: | :-: |
| 🚫 Pi-hole (DNS for the house) | ✅ | ✅ | ✅ |
| 🔐 Tailscale remote access | ✅ | ✅ | ✅ |
| 🗳️ Pi quorum vote | ✅ | ✅ | ✅ |
| 🏡 Homepage, 📊 Grafana, 🔥 Prometheus, 🚨 alerts | ✅ | ✅ | ❌ |
| 🗞️ n8n news digest (07:00 and 19:00) | ✅ | ✅ | ❌ (no digest) |
| 🖥️ `node-01` (storage node, replicas) | ✅ | ❌ | ❌ |

Eco keeps everything that matters day to day; Off is for when the PCs are not needed at all.

### ⚠️ Good to know

- **Never pull the power on a PC.** Use `lab-power shutdown`, so containers and ZFS stop cleanly.
- **Keep the Pi on.** It is DNS for the whole house, remote access and the cluster's third vote. Only if
  it really has to go off: `sudo poweroff` on the Pi, at home, after the PCs are off.
- **After a power cut the PCs stay off** (the BIOS "power on after power loss" setting is not used). When
  power is back and the Pi is up, run `lab-power full`.
- **No alert storm.** A planned shutdown silences that PC's alerts in Alertmanager; waking it removes the
  silence. In Off mode Alertmanager itself is off, so nothing is sent.
- **Cluster stays healthy in Eco.** One PC plus the Pi still have 2 of 3 votes. **Don't reboot the Pi in Eco**:
  node-02 would lose quorum and HA's watchdog would reboot it. Switch to Full first.

### 🧯 If `lab-power` does not work

| Problem | Fallback |
| --- | --- |
| A PC does not wake | Check `lab-power status` again after a minute; then press its power button briefly |
| A PC does not shut down | Proxmox web UI (`https://homelab-pi.<tailnet>.ts.net:8006` or `:8007`) → select the node → **Shutdown** |
| Nothing answers over SSH | At home: plug in a screen and keyboard, or press the power button **briefly** (graceful shutdown). Hold it only as a last resort |
| The Pi is unreachable | Remote access and DNS are down too; it needs hands on site (power cycle the Pi) |

### 🛡️ How it is secured

- The Pi's power key (`/etc/lab-power/id_ed25519`) is locked on each PC to the forced command
  `lab-power-agent`, which accepts only `status` and `shutdown`, and only from the Pi's address. Anything
  else is refused and logged (`journalctl -t lab-power` on the PC).
- Wake-on-LAN magic packets are sent from the Pi on the home network; nothing is exposed to the internet.
- Files: [`services/power/`](services/power/) (`lab-power`, `lab-power-agent`, `hosts.conf.example`).
- **Tested 2026-12-04:** cold start from full power-off (PCs up in 34 s and 50 s, all services in 111 s),
  `eco` → `full` (node-01 off in 29 s, back in 43 s), and `lab-power` run from the phone over Tailscale.

---

## 📝 Changelog

| Date | Change |
| --- | --- |
| 2026-12-04 | **High availability:** Homepage, monitoring and n8n fail over to node-01 (planned move 56 s, crash 167 s) and return to node-02. Proxmox metrics now come from both nodes; host alerts fire before service alerts. |
| 2026-12-04 | **Remote access is Tailscale.** The ISP line is behind CGNAT, so the WireGuard port-forward could never work; WireGuard retired. The Pi is a Tailscale subnet router with DNS through Pi-hole. |
| 2026-12-04 | **HTTPS everywhere on the tailnet.** `tailscale serve` gives Homepage, Grafana, n8n, Pi-hole and both Proxmox UIs Let's Encrypt certificates. Pi-hole's own web server moved to port 80 only. |
| 2026-12-04 | **`lab-power`** on the Pi: status, Wake-on-LAN, graceful shutdown, Full/Eco/Off modes, alert silencing. Tested from full power-off and from the phone. |
| 2026-12-04 | Router port mapping removed: **no inbound ports at all**. |
| 2026-12-04 | Devices moved; nothing changed. Self-healing now restarts `tailscaled` instead of WireGuard. |
| 2026-11-30 | **n8n news digest** to Telegram at 07:00 and 19:00. |
| 2026-11-30 | **Alerting and self-healing:** Alertmanager → Telegram, blackbox probes, remediator with whitelisted restarts. |
| 2026-11-30 | **Monitoring:** Prometheus, Grafana, pve-exporter, node_exporter on all devices. |
| 2026-11-30 | **Homepage** landing page; scrolling GIFs of the services in this README. |
| 2026-10-23 | Pi-hole fixed: 42 blocklists had been added as allowlists. |
| 2026-10-22 | Cluster `homebase` built: two Proxmox nodes on ZFS plus the Pi as quorum device. |

---

## 🗺️ Roadmap

- [ ] 📸 Replace every placeholder image with real screenshots
- [ ] 📋 Fill in hardware specs for both minis and the Pi
- [ ] ☁️ Finish the offsite backup leg
- [ ] 🧪 Run and document a full restore drill
- [ ] 🔐 Centralise secrets management
- [x] 🌐 TLS for every service (Let's Encrypt through Tailscale, 2026-12-04)
- [ ] 🚫 Add a secondary DNS resolver so Pi-hole isn't a single point of failure
- [ ] 🔌 Get both Proxmox PCs to gigabit: their link partners only offer 100 Mb/s (no line errors). Try a
  known-good Cat5e/Cat6 cable, then another port; long runs between rooms are a likely cause. Needs hands on site
- [ ] 📖 Turn the "Reserved" sections into real runbooks
- [ ] 🤖 Automate node provisioning end-to-end with OpenTofu

---

## 🙏 Acknowledgements

- [khuedoan/homelab](https://github.com/khuedoan/homelab) — the README that
  made me want to document mine properly 🌟
- [awesome-selfhosted](https://github.com/awesome-selfhosted/awesome-selfhosted)
  — the endless list of things to add to the roadmap 📚
- Everyone in `r/homelab` and `r/selfhosted` who posts their mistakes so the
  rest of us don't have to make them 💙

---

<div align="center">

**Built with too much coffee and just enough uptime.** ☕

*If you're reading this and something's broken — it's probably DNS.* 🌐

</div>
