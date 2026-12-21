# 📝 Changelog

[🏠 README](https://github.com/Wamae/myhomelab/blob/main/README.md) · [📚 All docs](README.md)

| Date | Change |
| --- | --- |
| 2026-12-21 | **Docs on GitBook**, public at [my-homelab.gitbook.io](https://my-homelab.gitbook.io/wamae-docs/). Every service is now listed with its HTTPS address only, at home too; the plain home addresses are being closed ([roadmap](roadmap.md)). The hardware page now covers the ISP router and the TP-Link access point, with a photo of the lab. |
| 2026-12-20 | **Security updates:** every PC, the Pi and every container fully updated (Proxmox 9.3, new kernels, rebooted one at a time with failover); Pi-hole, n8n, Homepage, Grafana and the blackbox exporter on newer versions. Serious issues with a fix went from 1,362 to 362, none of them exploited; what is left is inside images that have no newer release yet. The smart-device Wi-Fi now also stops devices on it from reaching each other, and `lab-backup eject` works. |
| 2026-12-20 | **News digest:** personal sections at the top; if one fails, the digest still goes out. The repo workflow now also matches the live one, with a unit test for the digest code. See [Services](services.md). |
| 2026-12-19 | **DocuSeal:** sign PDFs and prepare them for signing, on node-02 (CT 109) with failover, on Tailscale port 8447 and on Homepage. Private: only devices on Tailscale or at home. See [Services](services.md). |
| 2026-12-19 | **Smart-device Wi-Fi:** the Pi broadcasts a separate network for smart devices, starting with the washing machine. Internet only, every lookup through Pi-hole, and Telegram alerts when a device joins or tries to reach the house. See [Smart-device Wi-Fi](smart-wifi.md). |
| 2026-12-19 | **Photo app memory:** the Immich server gets 2 GB (was 1 GB), after thumbnails of big phone photos went past the limit. |
| 2026-12-19 | **Photo app guide:** how to search, back up the phone and look after Immich, in [Photos and videos](photos.md). The Homepage Photos tile now opens the Tailscale address, so it works away from home too. |
| 2026-12-18 | **Photo app:** Immich on node-01 (CT 108), on Tailscale port 8446. Search photos and videos by what's in them, by date or face. The GoPro footage is already in it; the phone app comes next. See [Services](services.md). |
| 2026-12-18 | **Backup drive and NAS:** a 4 TB encrypted drive on node-01 holds nightly backups of every container and a second copy of the photos and videos, and travels along as the offsite copy. node-01 shares `Media`, `Backup Drive` and `TimeMachine`. Four new alerts. See [Storage and backups](storage-and-backups.md). |
| 2026-12-17 | **One DHCP server:** the router hands out addresses, in a range that no server uses. DHCP in Pi-hole is off; its DNS and ad blocking are unchanged. |
| 2026-12-17 | **Deploy pipeline:** `just deploy` tests, plans and deploys with OpenTofu. The security check is the first app in it. See [Deploying changes](deploying.md). |
| 2026-12-17 | **Daily security check:** the Pi looks for known vulnerabilities on every machine and in every app, and reports to Telegram at 08:00. See [Security](security.md). |
| 2026-12-17 | **Hardening:** key-only SSH everywhere, the Proxmox firewall on both PCs, and encrypted copies of all secrets. See [Security](security.md). |
| 2026-12-17 | **README shortened** to a visual overview; the details moved to `docs/`. |
| 2026-12-17 | **20 more alerts** to Telegram: restarts after a power cut, internet outages, stopped containers, quorum, replication, disk health (SMART), memory, CPU and more, with unit tests. Severity now shows as 🚨, ⚠️ or ℹ️. |
| 2026-12-04 | **Personal apps** hosted on the servers, with HA and monitoring. |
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
