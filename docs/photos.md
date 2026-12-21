# 📸 Photos and videos (Immich)

[🏠 README](https://github.com/Wamae/myhomelab/blob/main/README.md) · [📚 All docs](README.md)

A private Google Photos on node-01. Browse every photo and video, and **search by what's in them** ("car",
"beach", "night sky"), by date, place or face. The phone backs up its camera roll here. The technical details
are in [Services → Photos](services.md#-photos-immich).

```mermaid
graph LR
    P["📱 Immich app"] -->|"Tailscale, or home Wi-Fi"| I["📸 Immich<br/>CT 108, node-01"]
    I --> M["📂 Media share<br/>phone/YYYY/YYYY-MM-DD/"]
    G["💻 GoPro and Mac media<br/>(Media share)"] -->|read-only| I
    M -->|"when plugged in"| D["💾 Backup drive"]
```

## 🌐 Opening it

| From | Address |
| --- | --- |
| 🌍 Anywhere, home included, with Tailscale on | `https://homelab-pi.<tailnet>.ts.net:8446` |
| 🏡 Homepage | The **Photos** tile, in the Media group. It opens the Tailscale address, so it works at home and away |

The login is in the password manager (one owner account, no sign-ups).

## 🔍 Finding things

- **Search bar:** type what's in the picture ("car", "football", "sunset") or a place. Add a year to narrow it
  down ("beach 2024").
- **Filters** (the sliders icon next to the search bar): a date range, a person, a place, photos or videos only.
- **People:** faces are grouped by themselves. Give a group a name once, then search by that name.
- **Map** and **timeline**: in the left menu.

New photos are searchable once Immich has processed them. After a big upload that takes hours: it works
through one file at a time so node-01 stays responsive.

## 📱 Backing up the phone

Once, in the Immich app on the phone:

1. Install **Immich** from the Play Store and log in with the Tailscale address above (Tailscale on).
2. **At home too:** keep Tailscale on, and leave **Automatic URL switching** off (profile picture → **Settings**
   → **Networking**). The app then always uses the HTTPS address, so your login never crosses the Wi-Fi
   unencrypted. In practice it isn't slower: node-01's 100 Mb/s link is the limit either way.
3. **What to back up:** the cloud icon (top right) → **Select albums** → **Camera**, plus any other album you
   want (Screenshots, WhatsApp…). **All** works too.
4. Check the total on the backup screen. **The Media share holds 280 GB** (an alert fires at 80%): if the
   phone has more, back up the albums that matter first.
5. **Start backup**, then turn on **Background backup**, with **only on Wi-Fi** and **only while charging**.

The first upload is long: at home node-01's link moves about 40 GB an hour. Keep the phone plugged in, on Wi-Fi
and with the app open. After that, new photos go up by themselves.

The phone keeps its own copies. To free space on it, use **Free up space** in the app's settings: it only removes
photos that are already on the server.

## 📂 Where the files are

| What | Where | Copies |
| --- | --- | --- |
| 📱 The phone's photos and videos | Media share, `phone/YYYY/YYYY-MM-DD/`, original names | node-01 and the backup drive |
| 🎥 GoPro, Mac photos, Photos libraries | Media share, `gopro/`, `photos/`, `photos-library/`. Immich only reads them (an "external library") | node-01 and the backup drive |
| 🖼️ Thumbnails, video copies for streaming, search data | node-01 only (`/tank/immich`) | Rebuilt by Immich if lost |
| 🗃️ Albums, faces, names, favourites | Immich's database, inside CT 108 | The nightly container backup |

- **New photos from the Mac or the GoPro:** put them in the Media share (`gopro/` or `photos/`, in a
  `YYYY/YYYY-MM-DD/` folder). Immich finds them on its daily scan, or straight away with
  **Administration → External Libraries → Mac and GoPro → Scan**.
- **Deleting in Immich:** deleting a phone upload moves it to Immich's trash (kept 30 days), then removes it
  from node-01. The backup drive keeps its copy. Files in the read-only library can't be deleted from
  Immich: delete them in the Media share.
- **A file deleted by mistake:** see [Storage and backups → Restoring](storage-and-backups.md#-restoring).

## 🛠️ Looking after it

| Situation | What to do |
| --- | --- |
| ⬆️ Upgrading Immich | Read Immich's release notes for breaking changes, put the new version and digests in [`services/photos/docker-compose.yml`](https://github.com/Wamae/myhomelab/blob/main/services/photos/docker-compose.yml), then `just deploy`. The database and settings are kept |
| ♻️ Container lost | `just deploy` recreates CT 108 and starts Immich. Restore the container from the nightly backup to get albums, faces and names back. The photos themselves are on node-01's disk, not in the container |
| 🐢 Slow or not responding | Usually a big job running (a new upload, video conversion). **Administration → Jobs** shows it. It runs one file at a time, so it catches up |
| 📈 Space alert on the Media share | Free space or move older media to the drive only. Thumbnails and video copies have their own 60 GB limit on node-01 |
| 🔌 node-02 failed over to node-01 | node-01 then runs everything on 8 GB. If it struggles, pause the jobs in **Administration → Jobs** until node-02 is back |
| 🚨 Immich is down | Monitoring probes it every minute and alerts. Docker restarts it by itself; the remediator doesn't touch it |

## ⚙️ How it is set up

- **Settings changed from Immich's defaults:** uploads named by date (`{{y}}/{{y}}-{{MM}}-{{dd}}/{{filename}}`,
  in the `phone` folder), the small `ViT-B-32` search model, every job one at a time, and video conversion
  on 2 threads. They live in Immich's database (**Administration → Settings**), not in the repo.
- **Skipped in the library:** GoPro `.LRV` previews and `.THM` thumbnails, snapshots and macOS `._` files.
- **Privacy:** it runs only in the lab. Search and face recognition happen on node-01; nothing is sent to an
  outside service. The container can't reach the Proxmox hosts.
