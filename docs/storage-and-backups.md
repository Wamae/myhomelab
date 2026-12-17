# 🛟 Storage and backups

[🏠 README](https://github.com/Wamae/myhomelab/blob/main/README.md) · [📚 All docs](README.md)

> ⚠️ **There is no full backup yet.** Replication protects against one PC failing, not against deleted files,
> a bad update, theft or fire: a mistake is copied to the other PC within 10 minutes.

## 📍 What exists today

| Protection | Covers | Where the copy is |
| --- | --- | --- |
| ✅ ZFS replication, every 10 min | Containers 100–103 | The other PC |
| ✅ Nightly database dump, 02:30 | Personal apps | Their container and its replica, so still only on the two PCs |
| ✅ Config in git | Everything in `services/` | GitHub, after each push |
| ⬜ Copy on a separate disk | | Planned: a dedicated backup SSD |
| ⬜ Offsite copy | | Planned |

## 🧪 Restore drills to do

A backup is only real once something has been restored from it.

- [ ] Restore a single file
- [ ] Restore a personal app's database
- [ ] Rebuild a service from backup on a clean node
- [ ] Time it and write down the number

## 🗄️ File shares and TrueNAS (planned)

Neither exists yet. The original plan was TrueNAS with SMB shares for media, documents and backups, but
TrueNAS expects its own disk and each PC has only one. The choice between TrueNAS on the shared disk and a
plain SMB share is still open.
