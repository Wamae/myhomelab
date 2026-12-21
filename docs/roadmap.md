# 🗺️ Roadmap

[🏠 README](https://github.com/Wamae/myhomelab/blob/main/README.md) · [📚 All docs](README.md)

In rough order:

- [ ] 🔌 Recover by itself after a power cut, and warn when monitoring itself is down
- [ ] 🧪 A timed restore drill: rebuild a service from backup on a clean node
- [ ] 🔋 A UPS for the PCs, the Pi and the router
- [ ] 🔐 2FA on Proxmox, and a firewall around each container
- [ ] 🔒 HTTPS on the home network too, so a guest's infected phone or laptop on the Wi-Fi can't read logins: Homepage's tiles open the HTTPS addresses (Grafana, Prometheus, n8n and Pi-hole still open plain ones), the plain `http://` ports answer only to the Pi (which adds the HTTPS), Prometheus gets an HTTPS address, only the Pi may reach Alertmanager, and Samba requires encryption
- [ ] 🚫 A second DNS server, so Pi-hole isn't a single point of failure
- [ ] 🏎️ Gigabit for both PCs: they link at 100 Mb/s because the TP-Link access point they plug into has 100 Mb/s ports. A gigabit switch, or free gigabit ports on the ZTE
- [ ] 🗄️ A media share
- [ ] 📱 Phone photo backup through the Immich app (measure the phone's media first: the Media folder holds 280 GB)
- [ ] 🧠 Pause the photo app's machine learning while node-01 runs node-02's services after a failover
- [ ] 💻 Mac backups with Time Machine to the backup drive
- [ ] ⏏️ Eject the backup drive from the phone or Mac with one tap
- [ ] 🎛️ 16 GB of memory in node-01, so the photo app and a failover fit together
- [ ] ☁️ A cloud copy of the photos and videos, before the media folder fills up
- [ ] 🏗️ Move the other services to the OpenTofu pipeline, then add Ansible, so a node can be rebuilt with one command
- [ ] 🧪 An isolated lab network for experiments
- [ ] 🏷️ Owner: set the GitHub repo's **About** description (gear icon next to About) to *Homelab: two mini PCs and a Raspberry Pi running Proxmox, with failover, monitoring and Telegram alerts*
- [x] ✍️ DocuSeal for signing documents, private, with failover (2026-12-19)
- [x] 📶 Smart-device Wi-Fi from the Pi: internet only, every lookup through Pi-hole, alerts for new devices and blocked attempts (2026-12-19)
- [x] 📸 Immich photo app on node-01: search by content, date and face, linked from Homepage (2026-12-18)
- [x] 💾 Encrypted backup drive that travels as the offsite copy: nightly container backups, photos and videos, NAS shares, restore drill (2026-12-18)
- [x] 🔎 Daily vulnerability check to Telegram, deployed with OpenTofu (2026-12-17)
- [x] 🔐 Key-only SSH, Proxmox firewall and encrypted secrets (2026-12-17)
- [x] 🌐 HTTPS for every service (2026-12-04)
- [x] 🛡️ High availability (2026-12-04)
