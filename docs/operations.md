# 🧰 Day-to-day operations

[🏠 README](https://github.com/Wamae/myhomelab/blob/main/README.md) · [📚 All docs](README.md)

The stuff you only remember you needed at the worst possible time. 😬

| Situation | Playbook |
| --- | --- |
| 🔌 A node went down | Check quorum first, then power/network, then logs |
| 🚫 "The internet is down" | Check the Pi — it's Pi-hole/DNS more often than not |
| 🚨 Alert fired | Look it up in [Monitoring and alerts](monitoring.md), then Grafana → Prometheus → node logs |
| 💽 Disk filling up | Snapshots are usually the culprit 📸 |
| 🔄 Planned maintenance | Drain the node, patch, reboot, verify quorum ✅ (`lab-power status`) |
| 🐳 Docker won't start after a failover | [Runbook](high-availability.md) (corrupt containerd metadata) |
| 🧨 Total rebuild | By hand: Proxmox, then each service from [`services/`](https://github.com/Wamae/myhomelab/tree/main/services). The security check, the backup drive, the photo app, the smart-device Wi-Fi and DocuSeal are automated so far: see [Deploying changes](deploying.md) |
| 🔎 The security check found something | Update what it names, starting with anything attackers already use, then `just scan` to check again |
| ⏏️ Taking the backup drive along | `ssh root@node-01 lab-backup eject`, unplug after "Safe to unplug". Plug it back in at home: it catches up by itself ([Storage and backups](storage-and-backups.md)) |
| 📸 Photo app: phone backup, upgrade, slow | [Photos and videos](photos.md) |
| 📶 Connect a smart device, or it can't connect | [Smart-device Wi-Fi](smart-wifi.md) |
| ♻️ Restore a container or a file | [Storage and backups → Restoring](storage-and-backups.md) |
| ⚡ Switch the PCs on or off | SSH to the Pi, then `lab-power …` (see [Power](power.md)) |
