# 🧊 Cluster and network

[🏠 README](https://github.com/Wamae/myhomelab/blob/main/README.md) · [📚 All docs](README.md)

Two Proxmox PCs do the work; the Raspberry Pi keeps the house online and casts the deciding vote.

```mermaid
graph LR
    subgraph CLUSTER["🧊 Cluster homebase"]
        N2["🖥️ node-02<br/>runs the services"]
        N1["🖥️ node-01<br/>standby copies"]
        N3["🍓 node-03 (Pi)<br/>third vote"]
        N2 -->|"copy every 10 min"| N1
        N1 <-.->|heartbeat| N2
        N3 -.->|vote| N1 & N2
    end
```

## 🌐 Network map

| Device | Hostname | IP | Role |
| --- | --- | --- | --- |
| 🛜 ISP router | ZTE | `192.168.X.X` | Gateway to the internet, DHCP for the house; see [Hardware → Network](hardware.md#-network) |
| 📶 Access point | TP-Link TL-WR840N | `192.168.X.X` | Connects both PCs to the home network (100 Mb/s ports) |
| 🖥️ PC 1 | `node-01.home.arpa` | `192.168.X.X` | Standby: replicas of every container, takes over if node-02 fails |
| 🖥️ PC 2 | `node-02.home.arpa` | `192.168.X.X` | Runs the services |
| 🍓 Pi | `node-03` (OS hostname still `raspberrypi`) | `192.168.X.X` | Quorum vote, Pi-hole DNS, Tailscale, `lab-power`, the [smart-device Wi-Fi](smart-wifi.md) (its own `192.168.X.X/24`); always on |
| 🏡 CT 100 | `homepage` | `192.168.X.X` | Homepage |
| 📊 CT 101 | `monitoring` | `192.168.X.X` | Prometheus, Grafana, Alertmanager, remediator |
| 🗞️ CT 102 | `n8n` | `192.168.X.X` | News digest |
| 🌱 CT 103 | – | `192.168.X.X` | Personal apps |
| 📸 CT 108 | `photos` (node-01) | `192.168.X.X` | Immich photo app |
| ✍️ CT 109 | `docuseal` | `192.168.X.X` | DocuSeal document signing |

Containers are unprivileged Debian 13 LXCs with Docker inside. Real addresses are kept out of git.

> ❗ The Pi decides both **cluster quorum** and **whether the internet works** at home, so it runs
> nothing heavy and stays on.

## 🗳️ Cluster and quorum

- Cluster `homebase`: `node-01` and `node-02` (one vote each) plus the Pi as QDevice (one vote).
  3 votes expected, 2 needed, so either PC can go down and the cluster stays quorate.
- Check it with `pvecm status` on either node: look for `Flags: Quorate Qdevice`.
- The Pi runs `corosync-qnetd`; both nodes run `corosync-qdevice`. node-01's root key is
  authorized for root on the Pi, which `pvecm qdevice` needs to manage the device.

## 💽 Storage on each PC

- Stock install was ext4 on LVM with an empty LVM-thin pool. That pool was replaced by an LVM
  volume `pve/zfsdata` holding ZFS pool `tank` (lz4, ashift 12), so storage replication works.
- ZFS ARC capped at 1 GiB (`/etc/modprobe.d/zfs.conf`) to leave RAM for guests.
- A systemd drop-in (`lvm-first.conf` on `zfs-import-cache` and `zfs-import-scan`) activates
  `pve/zfsdata` before ZFS imports the pool at boot. Verified with a reboot.

## 🔑 SSH access

- On Proxmox, root's `authorized_keys` is shared by the whole cluster. Per-device admin keys
  live in a node-local `/root/.ssh/authorized_keys.local`, enabled by
  `/etc/ssh/sshd_config.d/10-local-keys.conf`, so one key opens one node only.
