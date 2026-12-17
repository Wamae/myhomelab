# 🖥️ Hardware

[🏠 README](https://github.com/Wamae/myhomelab/blob/main/README.md) · [📚 All docs](README.md)

## 🖥️ The two PCs

Two near-identical HP desktop minis with the same CPU, memory and disk size.

| Spec | Minimum | What I actually run | Notes |
| --- | --- | --- | --- |
| 🧩 Model | Any small PC | node-01: HP ProDesk 600 G3 DM · node-02: HP EliteDesk 800 G3 DM 35W | Read from the BIOS, 2026-12-17 |
| 🧠 CPU | 4 cores | Intel Core i5-6500T, 4 cores, up to 3.1 GHz | 35 W class, 6th gen |
| 🎛️ RAM | 8 GB | 8 GB (7.6 GiB usable) | Tight. Supports up to 32 GB DDR4 SODIMM |
| 💽 Disk | 1 | One 500 GB 2.5" HDD (spinning), LVM: 96 GB root, 8 GB swap, ~338 GB ZFS pool `tank` | Proxmox VE 9.2 on kernel 7.0 |
| 🎮 GPU | _none needed_ | Intel HD Graphics 530 (integrated) | No discrete GPU, CPU-only rendering |
| 🔌 NIC | Wired gigabit | Onboard Intel (e1000e driver), gigabit capable | Links at only 100 Mb/s: needs a cable or port swap on site |
| ⚡ Power draw | | Not measured | |
| 🖧 BIOS / IPMI | Wake-on-LAN | Wake-on-LAN (magic packet) enabled in the OS | Wakes from full power-off in 35–50 s. Intel AMT/vPro deliberately not used |

<details>
<summary>💡 Things worth checking before you buy 🛒</summary>

- Does the chassis physically fit the drives you want? 📏
- Is there a second M.2 or SATA slot for a mirror? 🪞
- Can it do **wake-on-LAN** and **auto power-on after outage**? 🔌
- How loud is the fan at 60% load, at 2am, in a bedroom? 🤫

</details>

## 🍓 Raspberry Pi

| Spec | Requirement | Mine | Notes |
| --- | --- | --- | --- |
| 🍓 Model | Pi 4 or newer | Raspberry Pi 5 Model B, Rev 1.0 | |
| 🧠 CPU | 4 cores | Broadcom BCM2712, 4 cores, 2.4 GHz | aarch64 |
| 🎛️ RAM | 4 GB | 8 GB | Plenty for Tailscale, Pi-hole and the quorum vote |
| 💾 Storage | Reliable, not a worn SD | 64 GB microSD, ext4 | SD cards die, consider USB SSD 💀 |
| 🔌 Power health | No undervoltage | 5.16 V, no throttling recorded | Checked with `vcgencmd` |
| 💿 OS | Current Debian | Debian GNU/Linux 13 (trixie), kernel 6.18 (rpt-rpi-2712) | |
| 🔌 PSU | Official 27 W | Not checked | Undervoltage = mystery reboots ⚡ |
| ❄️ Cooling | Active or good passive | Not checked | |
| 🖧 Network | Wired only | Wired gigabit (eth0) | Wired only for quorum 🔗 |

> 💡 The quorum node's only job is to **be reachable**. Give it wired ethernet, a
> good PSU, and boring hardware. Boring is a feature. 😴
