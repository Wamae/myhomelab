# Photos and videos

There are two copies of this folder: one on node-01 (`/tank/media`, always at home) and one on the
backup drive (`/mnt/backup/media`, carried along when away). New files go to node-01 first. They are copied
to the drive each time the drive is plugged in. Files deleted on node-01 are **not** deleted on the drive.

| Folder | What | Arranged by |
| --- | --- | --- |
| `gopro/` | GoPro footage and photos, with the camera's `.LRV` previews and `.THM` thumbnails next to each clip | Recording date |
| `photos/` | Other photos and videos | Date taken |
| `phone/` | The phone's camera roll, uploaded by the Immich app | Date taken |
| `photos-library/` | Whole copies of the Mac's Photos and Photo Booth libraries, as they were | Not rearranged |

## Folder names

`YYYY/YYYY-MM-DD/`, for example `2024/2024-12-12/`. Add a place or event after the date if you like
(`2024-12-12 Ethiopia`); the folders still sort by date.

Clips recorded while the camera's clock wasn't set carry dates in January 2016. They are in
`gopro/Unknown date (camera clock not set)/camera date 2016-01-02/` and similar, one folder per
camera day, so clips from one shoot stay together. Move them to the right date when you know it.

## Files

Original names are kept. GoPro splits long recordings into chapters: `GX010006.MP4`, `GX020006.MP4` and so
on are parts of one recording (number 0006). Its preview is `GL010006.LRV` and its thumbnail
`GX010006.THM`.

## Getting a deleted file back

Both copies keep daily snapshots for 30 days. Ask for a restore, or look under `.zfs/snapshot/` in the
share.
