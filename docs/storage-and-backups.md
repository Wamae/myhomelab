# 🛟 Storage and backups

[🏠 README](https://github.com/Wamae/myhomelab/blob/main/README.md) · [📚 All docs](README.md)

A **4 TB encrypted backup drive** is plugged into node-01 at home and **travels with the owner** when they're
away. That makes it the offsite copy too. node-01 also works as the lab's **NAS**.

## 📍 What exists today

| Protection | Covers | Where the copy is |
| --- | --- | --- |
| ✅ ZFS replication, every 10 min | Containers 100–103 | The other PC |
| ✅ Nightly container backups, 02:45 | Every container on both PCs | The backup drive (kept 7 daily, 4 weekly, 6 monthly) |
| ✅ Nightly database dump, 02:30 | Personal apps | Their container, so also in the nightly backup |
| ✅ Photos and videos | Media share | node-01 **and** the backup drive, with 30 days of daily snapshots |
| ✅ Config in git | Everything in `services/` | GitHub, after each push |
| ⬜ Mac backups | Time Machine | Planned: the TimeMachine share on the drive |

> ℹ️ Replication protects against one PC failing, not against deleted files or a bad update: a mistake is copied to
> the other PC within 10 minutes. That's what the backups on the drive are for.

## 💾 The backup drive

```mermaid
graph LR
    N2["🖥️ node-02<br/>containers"] -->|NFS, nightly| D
    N1["🖥️ node-01<br/>NAS · /tank/media"] -->|on plug-in| D["💾 Backup drive<br/>ZFS, encrypted"]
    Mac["💻 Mac"] -->|Media share| N1
    D -.->|carried along| Away["🎒 Away from home"]
```

| | |
| --- | --- |
| 💽 Disk | 4 TB 2.5" USB drive, one ZFS pool `backup`, AES-256-GCM encrypted |
| 🔑 Key | On node-01 (unlocks it on plug-in), an encrypted copy in `secrets/`, and in the password manager |
| 📂 Layout | `proxmox/` container backups (max 200 GB) · `timemachine/` the Mac (max 1.5 TB) · `media/` photos and videos |
| 🔌 Plug-in | node-01 notices the drive, unlocks it, then catches up: container backups if the last one is over a day old, and new media |
| 📱 Telegram | "Backup drive connected", then "up to date" or what failed |
| 🧰 Tool | `lab-backup` on node-01, files in [`services/backup/`](https://github.com/Wamae/myhomelab/tree/main/services/backup), deployed with [OpenTofu](deploying.md) |

### ⏏️ Before unplugging it

Unplugging without this can damage the backups:

```bash
ssh root@node-01 lab-backup eject   # waits for running jobs, then "Safe to unplug the backup drive."
ssh root@node-01 lab-backup status  # is it in, and how fresh is each backup
```

If it was pulled out anyway, plug it back in: `BackupDriveUnhealthy` fires until it's back.

### 🚨 Its alerts

| Alert | Fires when |
| --- | --- |
| `BackupDriveAway` | The drive hasn't been plugged in for 7 days |
| `BackupDriveUnhealthy` | The drive is attached but in trouble, usually unplugged without `eject` |
| `ContainerBackupStale` | The drive is in, but the newest container backup is over 36 h old |
| `BackupSpaceHigh` | The media folder on node-01 or the drive is over 80 % full |

## 🗂️ NAS shares on node-01

Samba, user `media` (password in the password manager and in `secrets/`). From the home network or over Tailscale.

| Share | What | Writable |
| --- | --- | --- |
| `Media` | Photos and videos, the copy that stays at home (`/tank/media`, max 280 GB) | ✅ Put new files here |
| `Backup Drive` | The drive's copy of the same, only while it's plugged in | 🔒 Read-only |
| `TimeMachine` | Mac backups, only while the drive is plugged in | Time Machine only |

On a Mac: Finder → **⌘K** → `smb://192.168.X.X` (node-01).

The phone's photos land in `phone/` through the [photo app](services.md). Media is arranged as `YYYY/YYYY-MM-DD/` by the day it was recorded, with original file names; a README in the
share explains the layout. Files deleted from `Media` stay on the drive.

## ♻️ Restoring

| What | How |
| --- | --- |
| A container | Proxmox UI → storage `backup-drive` → pick the backup → **Restore**. To look without touching the real one: restore it as a new ID, with its network unplugged |
| A deleted photo or video | `.zfs/snapshot/daily-YYYY-MM-DD/` in the share, or ask for a restore |
| Everything, if node-01 is lost | Plug the drive into node-02, `zpool import backup`, `zfs load-key -a` (the key from the password manager), `zfs mount -a` |

## 🧪 Restore drills

A backup is only real once something has been restored from it.

- [x] Restore a container from the drive: Homepage, as a new container with its network unplugged. Restored
      in 33 s and started (2026-12-18)
- [x] Copy media off the Mac and check every file's checksum on node-01 and on the drive (2026-12-18)
- [ ] Restore a single deleted file from a snapshot
- [ ] Restore a personal app's database
- [ ] Rebuild a service from backup on a clean node, and time it
