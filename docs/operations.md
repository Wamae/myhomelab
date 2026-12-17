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
| 🧨 Total rebuild | By hand: Proxmox, then each service from [`services/`](https://github.com/Wamae/myhomelab/tree/main/services). Only the security check is automated so far: see [Deploying changes](deploying.md) |
| 🔎 The security check found something | Update what it names, starting with anything attackers already use, then `just scan` to check again |
| ⚡ Switch the PCs on or off | SSH to the Pi, then `lab-power …` (see [Power](power.md)) |
