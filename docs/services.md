# 🚀 Services

[🏠 README](https://github.com/Wamae/myhomelab/blob/main/README.md) · [📚 All docs](README.md)

Grafana and Prometheus have their own page: [Monitoring and alerts](monitoring.md).

## 🏡 Homepage

<img src="images/homepage.gif" alt="Scrolling through the Homepage dashboard: cluster, monitoring, network and docs" width="100%">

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
| 📦 Deployment | Docker Compose in the LXC, image `ghcr.io/gethomepage/homepage:v2.10.0` (pinned), `/opt/homepage` |
| 💾 Persistent data | None beyond config; config lives in this repo at [`services/homepage/`](https://github.com/Wamae/myhomelab/tree/main/services/homepage) |
| 🔐 Secrets | Real IPs and the Proxmox token are in `/opt/homepage/.env` only (template: `.env.example`) |

- **Widgets:** Proxmox status for `node-01` and `node-02` through a **read-only** API token
  (`homepage@pve!dashboard`, role `PVEAuditor`); Pi-hole link with a site monitor.
- **No secrets in git:** the YAML uses `{{HOMEPAGE_VAR_*}}` placeholders that Homepage fills in from
  `.env` at start-up.
- **Deploy a config change:** copy `services/homepage/config/` to `/opt/homepage/config/` in the
  container; Homepage reloads it automatically.

## 🚫 Pi-hole

<img src="images/pihole.gif" alt="Scrolling through the Pi-hole dashboard, with client and domain panels blurred" width="100%">

The one service that lives on the **Raspberry Pi** 🍓. Network-wide DNS
filtering, so every device on the LAN gets ad and tracker blocking for free —
no client software, no per-device config, no arguing with anyone about
installing a browser extension. 🧼

**Why it's here**

- 🛡️ Blocks ads, trackers and malware domains for the *entire* house
- 📺 Covers devices that can't run a blocker — TVs, phones, IoT gadgets
- 👀 Query logs that are *very* good at exposing chatty devices
- 🪶 Tiny footprint — exactly what the quorum node can afford to spare

> ⚠️ Pi-hole is a **single point of failure for the whole house**. If the Pi goes
> down, everything loses DNS and the family notices in roughly 40 seconds. ⏱️
> A second DNS server is on the [roadmap](roadmap.md).

| Detail | Value |
| --- | --- |
| 🌐 URL | `https://homelab-pi.<tailnet>.ts.net:9443/admin/` (Tailscale) · `http://192.168.X.X/admin` (home) |
| 🍓 Node | `node-03` (the Pi) |
| 🔀 Upstream DNS | Cloudflare (`1.1.1.1`, `1.0.0.1`, IPv4 and IPv6) |
| 🚦 Blocklists | 62 enabled blocklists, about 3.6 million unique domains |
| 🏷️ Local DNS records | None yet |
| 📦 Deployment | Native install (Pi-hole v6), not a container |
| 🏠 DHCP | Off. The router hands out addresses, in a range that no server uses, and names Pi-hole as the DNS server |

**Blocklist clean-up (2026-10-23).** In Pi-hole v6 every list is either *block* or *allow*, and allow wins.
42 blocklists had been added as *allow*, which unblocked about 1.37 million ad, tracker, phishing and
malware domains. They are now disabled (39 were duplicates of existing blocklists, 3 were broken
entries); the one without a twin was switched to *block*. The Kowabit list was disabled because it
blocks `youtube.com` and `bbc.co.uk`. Nothing was deleted, every changed list carries a `[claude …]`
comment, and the database before the change is saved on the Pi as `gravity.db.claude-bak-*`.

> 💡 When adding a list in the Pi-hole web UI, use **Lists → Add blocklist**. Adding it on the allow side
> turns an ad list into an "unblock these ads" list.

## 🗞️ n8n: the news digest

One job only: twice a day, collect the headlines I care about and send them to Telegram. 📬

```
⏰ 07:00 / 19:00 ─► Collect news (RSS) ─► Football scores ─► MaishaOS today ─► MaishaOS tomorrow ─► Build digest ─► Telegram bot
   ▶ Run now ──────┘                   (football-data.org)    (agenda API, both calls optional)
```

| Section | Sources |
| --- | --- |
| 💰 Finance — Global | BBC Business, CNBC |
| 🇰🇪 Finance — Kenya | Business Daily, Google News (economy, NSE, shilling, CBK, Treasury) |
| 🤖 AI | TechCrunch AI, The Verge AI |
| 📅 MaishaOS | Top of the digest. 07:00: **Today** (overdue, due and planned tasks, habits). 19:00: **Done today** (tasks and habits done), then **Tomorrow** (due, planned, still overdue, habits scheduled). If MaishaOS does not answer, the digest says so and carries on |
| ⚽ Scores | Premier League and Champions League results, live games and fixtures (football-data.org, free key) |
| ⚽ Premier League · UEFA · 🇰🇪 Kenyan Premier League | Google News (the free score API does not cover the KPL) |
| 🏎️ Formula 1 | formula1.com, BBC F1 |
| 🏗️ Distributed system design (learning) | ByteByteGo, Martin Fowler, InfoQ architecture, Netflix Tech Blog, AWS Architecture Blog. Looks back 7 days, 3 items, and never repeats an item already sent |
| 🎓 Football coaching (learning) | Coaches' Voice, Spielverlagerung, Google News. Same rules as the other learning topic |
| 📘 PMP study topic | One task from the PMP exam outline per digest, with a note and what to review; advances every 12 hours |

Each news section has the newest 5 headlines from the last 13 hours. Duplicates removed,
**headlines and links only** (no AI summaries: n8n never calls an outside AI service).

| Detail | Value |
| --- | --- |
| 🌐 URL | `https://homelab-pi.<tailnet>.ts.net:5678` (Tailscale) · `http://192.168.X.X:5678` (home); owner account in the password manager |
| 🖥️ Node | `node-02`, LXC `102` (`n8n`: unprivileged Debian 13, 2 vCPU, 1 GB, 10 GB on `local-zfs`), replicated to `node-01` |
| 📦 Deployment | Docker Compose, `n8nio/n8n:2.50.16` (pinned), [`services/n8n/`](https://github.com/Wamae/myhomelab/tree/main/services/n8n) |
| 🧾 Workflow | [`services/n8n/workflows/news-digest.json`](https://github.com/Wamae/myhomelab/blob/main/services/n8n/workflows/news-digest.json); the Telegram chat ID and the MaishaOS address (`__MAISHAOS_URL__`) are filled in on deploy |
| 🔐 Secrets | Telegram bot token, football-data.org key and the MaishaOS agenda token (credential `MaishaOS agenda`, a Bearer header) are n8n credentials, encrypted with `N8N_ENCRYPTION_KEY` (only in the container's `.env`) |
| 🙊 Telemetry | Off: diagnostics, version checks, templates and personalisation disabled |
| 🩺 Monitoring | Health probe on `/healthz`; a failing n8n container is restarted by the remediator |

## 📸 Photos: Immich

A private Google Photos: browse every photo and video, and **search by what's in them** ("car", "beach",
"night sky"), by date, place or face. The phone app backs up the camera roll to the NAS.
How to use it, back up the phone and look after it: [Photos and videos](photos.md).

```
📱 Immich app ──► Tailscale ──► Immich (CT 108) ──► Media share: phone/YYYY/YYYY-MM-DD/
💻 Media share (GoPro, photos) ─────────────────► read-only library ──► search, faces, map
```

| Detail | Value |
| --- | --- |
| 🌐 URL | `https://homelab-pi.<tailnet>.ts.net:8446` (Tailscale, also for the phone app) · `http://192.168.X.X:2283` (home) |
| 🖥️ Node | `node-01`, LXC `108` (`photos`: unprivileged Debian 13, 4 vCPU, 4.5 GB, 20 GB on `local-zfs`). Not HA: it stays with node-01's media |
| 📦 Deployment | Docker Compose, Immich `v4.0.0` (pinned by digest), deployed with [OpenTofu](deploying.md) through `pct`, so the container has no SSH server. Files: [`services/photos/`](https://github.com/Wamae/myhomelab/tree/main/services/photos) |
| 📂 Files | Phone uploads: `/tank/media/phone` (Media share, copied to the backup drive). GoPro and other photos: read-only library. Thumbnails and video copies: `/tank/immich` (rebuilt if lost, not on the drive) |
| 🧠 Search | Smart search with the small `ViT-B-32` model, faces, OCR. One job at a time, so node-01's disk and memory stay usable |
| 🎛️ Memory | Server 2 GB, machine learning 1.25 GB (model unloaded after 5 idle minutes), database 768 MB, Redis 128 MB |
| 🔐 Secrets | Admin login in `secrets/photos-admin.enc` and the password manager; the database password only in the container's `.env` |
| 🩺 Monitoring | Health probe on `/api/server/ping` (`ContainerDown` reports it; Docker restarts it itself) |
| 🧱 Firewall | In the `apps` set: may not reach the Proxmox hosts |

## ✍️ Documents: DocuSeal

Sign PDFs, and prepare documents for others to sign: upload a PDF, drag signature, date and text fields
onto it, then share the signing link. Signed copies carry an audit trail. Private like everything else,
so only devices on Tailscale or at home can open it, and links are shared by hand (no email set up).

| Detail | Value |
| --- | --- |
| 🌐 URL | `https://homelab-pi.<tailnet>.ts.net:8447` (Tailscale) · `http://192.168.X.X:3000` (home) · the **DocuSeal** tile on Homepage |
| 👤 Login | Owner account in `secrets/docuseal-admin.enc` and the password manager. Name, email and password can be changed in its **Settings** |
| 🖥️ Node | `node-02`, LXC `109` (`docuseal`: unprivileged Debian 13, 2 vCPU, 1 GB, 8 GB on `local-zfs`), replicated to `node-01` and HA like the services above |
| 📦 Deployment | Docker Compose, DocuSeal `3.4.3` (pinned by digest), deployed with [OpenTofu](deploying.md) through `pct`. Files: [`services/docuseal/`](https://github.com/Wamae/myhomelab/tree/main/services/docuseal) |
| 📂 Data | Documents, signatures and settings in `/opt/docuseal/data` (its built-in SQLite database), so they are in the nightly container backup and the standby copy |
| 🩺 Monitoring | Health probe on `/up` (`ContainerDown` reports it; Docker restarts it itself) |
| 🧱 Firewall | In the `apps` set: may not reach the Proxmox hosts |

- **Upgrading:** read the release notes, put the new version and digest in `docker-compose.yml`, `just deploy`.
  The deploy targets node-02, so run it while DocuSeal is at home there.
- **Someone outside Tailscale needs to sign:** it would need a public address (Tailscale Funnel). Not set up:
  decide that when it's needed.

## 🌱 Personal apps

I also run some personal apps on the servers, with the same failover, monitoring and private access as
everything else.
