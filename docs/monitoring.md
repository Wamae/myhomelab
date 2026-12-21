# 🚨 Monitoring and alerts

[🏠 README](https://github.com/Wamae/myhomelab/blob/main/README.md) · [📚 All docs](README.md)

## 📊 Grafana

<img src="images/grafana.gif" alt="Scrolling through the Grafana Node Exporter Full dashboard for node-01" width="100%">

Where numbers become pictures. 🎨 Every node's CPU, memory, disk and network
lands here so I can tell the difference between "it's slow" and "it's *actually*
slow".

**Why it's here**

- 📈 Node-level resource dashboards for all three machines
- 🌡️ Temperature and power trends (the Pi runs hot in summer ☀️)
- 🧾 Historical context — "was it always like this?" 🕰️
- 🔗 One click away from Homepage

| Detail | Value |
| --- | --- |
| 🌐 URL | `https://homelab-pi.<tailnet>.ts.net:8443` (Tailscale, at home too); user `admin`, password in the password manager |
| 🖥️ Node | `node-02`, LXC `101` (`monitoring`, shared with Prometheus) |
| 📦 Deployment | Docker Compose, image `grafana/grafana:13.3.3` (pinned), [`services/monitoring/`](https://github.com/Wamae/myhomelab/tree/main/services/monitoring) |
| 🔌 Data sources | Prometheus (provisioned, uid `prometheus`) |
| 📊 Key dashboards | *Node Exporter Full* (grafana.com 1860) and *Proxmox via Prometheus* (10347), folder **Homelab** |
| 🙊 Telemetry | Off: usage reporting, update checks, news feed and feedback links disabled |

Data source and dashboards are provisioned from files in the repo, so a rebuilt container comes
back with the same dashboards. Sign-up and anonymous access are disabled.

## 🔥 Prometheus

<img src="images/prometheus.gif" alt="Scrolling through Prometheus target health and alert rules" width="100%">

Scrapes everything, forgets nothing, and shouts when something's wrong. 📣
Grafana gets the credit; Prometheus does the work.

**Why it's here**

- 🎯 Scrapes node exporters across all three nodes
- ⏰ Time-series storage backing every Grafana panel
- 🚨 38 alert rules, from power loss to failing disks
- 📬 Alertmanager routing so I hear about it *before* the family does 😅

| Detail | Value |
| --- | --- |
| 🌐 URL | No HTTPS address yet: browse its metrics in Grafana (**Explore**). Its own pages get one with the home-network HTTPS work on the [roadmap](roadmap.md) |
| 🖥️ Node | `node-02`, LXC `101` (`monitoring`: unprivileged Debian 13, 2 vCPU, 1.5 GB, 20 GB on `local-zfs`) |
| 📦 Deployment | Docker Compose, `prom/prometheus:v3.16.0` + `prompve/prometheus-pve-exporter:3.12.0` |
| 🎯 Scrape targets | `node_exporter` (Debian package) on `node-01`, `node-02`, `node-03`; Proxmox API via pve-exporter |
| 🔐 Proxmox access | Read-only token `prometheus@pve!exporter` (role `PVEAuditor`), secret only in the container's `.env` |
| ⏳ Retention | 30 days or 8 GB, whichever comes first; scrape every 30 s |
| 📬 Alert routing | Alertmanager `v0.35.1` → Telegram bot, plus the remediator for self-healing alerts |
| 🔭 Probes | blackbox_exporter `v0.30.0`: SSH on every device, Pi-hole DNS, web endpoints, and the internet (a TCP connect to Telegram's API, which alerts already use) |

## 🚨 Alerting and self-healing

```
Prometheus rules ──► Alertmanager ─┬─► Telegram (every alert, firing and resolved)
                                   └─► remediator ── SSH, forced command ──► whitelisted restart
```

Messages start with 🚨 critical, ⚠️ warning, ℹ️ news or ✅ resolved. An unresolved alert repeats every 4 hours.

### 🔧 Fixed automatically, and reported

| Alert | Fires when | Automatic fix |
| --- | --- | --- |
| `ServiceDown` | `pihole-FTL` or `tailscaled` not active for 1 min | Restart it on the Pi |
| `NodeExporterDown` | A host's `node_exporter` silent for 3 min | Restart it on that host |
| `ContainerDown` | Homepage, Grafana or n8n not answering for 1 min | `docker restart` |
| `PveExporterDown` | Proxmox metrics missing from **both** nodes for 2 min | `docker restart pve-exporter` |

### 🚨 Critical

| Alert | Fires when |
| --- | --- |
| `HostUnreachable` | A device doesn't answer on SSH for 2 min (hides the alerts this causes) |
| `ProxmoxNodeOffline` | Proxmox reports a PC offline for 3 min |
| `GuestDown` | A container that should be running is stopped for 5 min (longer than a failover takes) |
| `HaServiceError` | High availability is stuck for a container for 5 min |
| `ClusterNoQuorum` | The cluster lost its majority for 2 min |
| `PiholeDnsFailing` | Pi-hole doesn't answer DNS for 2 min |
| `ZfsPoolNotOnline` | A ZFS pool is degraded or faulted |
| `DiskFailing` | A disk's own health check (SMART) says it is failing |
| `DiskSpaceCritical` | Under 5 % free |
| `BackupDriveUnhealthy` | The backup drive is in trouble, usually unplugged without `lab-backup eject` |
| Personal app down | A personal app is down for 2 min |

### ⚠️ Warning

| Alert | Fires when |
| --- | --- |
| `DiskBadSectors` | A disk reports any bad sector |
| `DiskHealthUnknown` | No disk health report for 6 h |
| `DiskSpaceLow` · `GuestDiskHigh` · `StorageHigh` | Host under 15 % free · container over 85 % used · ZFS storage over 80 % used |
| `MemoryLow` · `GuestMemoryHigh` · `OutOfMemoryKill` | Host under 10 % free · container over 90 % used · a process was killed |
| `CpuHigh` · `DiskBusy` | Over 90 % CPU · over 30 % waiting for disk, for 15 min |
| `HighTemperature` | Over 80 °C for 5 min |
| `PiUndervoltage` | The Pi isn't getting enough power |
| `QuorumDeviceDown` | The Pi's vote is missing, so failover wouldn't work |
| `ReplicationFailing` | A standby copy keeps failing or is over an hour old |
| Personal app backup late · errors | No backup for 26 h · more than 3 server errors in 10 min |
| `BackupDriveAway` · `ContainerBackupStale` · `BackupSpaceHigh` | Backup drive not plugged in for 7 days · plugged in but no container backup for 36 h · media folder over 80 % full ([details](storage-and-backups.md)) |
| `SmartWifiDown` · `SmartDeviceRefused` | The smart-device Wi-Fi is down · a smart device tried to reach the home network or the Pi ([details](smart-wifi.md)) |
| `ScrapeTargetDown` · `ClockNotSynced` | Prometheus can't collect something · a clock has drifted |

### ℹ️ News

| Alert | Fires when |
| --- | --- |
| `HostRestarted` | A device started in the last 15 min. After a power cut, this is how you find out |
| `InternetWasDown` | The internet is back after an outage of more than 2 min |
| `SmartWifiNewDevice` | A device joined the smart-device Wi-Fi for the first time |

> ℹ️ **Blind spot:** Prometheus runs on the PCs, so while both are off nothing can alert. `HostRestarted`
> reports it once they are back. A watcher on the Pi is on the [roadmap](roadmap.md).

### 🛠️ Changing the rules

Rules are in [`rules/lab.yml`](https://github.com/Wamae/myhomelab/blob/main/services/monitoring/prometheus/rules/lab.yml), with unit tests in
[`tests/lab_test.yml`](https://github.com/Wamae/myhomelab/blob/main/services/monitoring/prometheus/tests/lab_test.yml). From `services/monitoring`:

```bash
docker run --rm -v "$PWD/prometheus:/p:ro" --entrypoint promtool prom/prometheus:v3.16.0 test rules /p/tests/lab_test.yml
```

Then write the file's contents into the existing one in `/opt/monitoring` (it is a bind mount, so don't
replace it) and reload with `docker compose kill -s HUP prometheus`.

**Disk health** comes from [`hosts/smart-metrics`](https://github.com/Wamae/myhomelab/blob/main/services/monitoring/hosts/smart-metrics), an hourly
read-only check on both PCs that `node_exporter` picks up.

### 🔒 How it is secured

**Guard rails.** The remediator (a small Python service with no published port) may only run the
restarts listed in `remediator.py`, at most 3 per target per hour. Its SSH key is locked on every
host to the forced command `/usr/local/sbin/lab-remediate` and to the monitoring container's
address, and that script only accepts names from the host's `/etc/lab-remediate.conf`
(templates in [`services/monitoring/remediator/hosts/`](https://github.com/Wamae/myhomelab/tree/main/services/monitoring/remediator/hosts)).
Every attempt is logged with `logger -t lab-remediate` on the target host:
`journalctl -t lab-remediate`.

**Telegram.** The bot token lives only in `/opt/monitoring/secrets/telegram_token` (mode 400) and
the chat ID in `.env`; `alertmanager/alertmanager.yml.tmpl` becomes `alertmanager.yml` on deploy
with the chat ID filled in.

**Watchdogs.** The Pi's hardware watchdog is on (`RuntimeWatchdogSec=1min`, Raspberry Pi OS
default), so a hung Pi reboots itself. Docker restart policies bring back crashed containers. The
Proxmox nodes' watchdog (`watchdog-mux`) is armed, because HA resources exist.
