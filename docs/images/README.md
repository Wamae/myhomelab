# 🖼️ Images

Photos of the hardware and animated screenshots (GIFs that scroll through each page) used in the root [`README.md`](../../README.md) and the docs pages. `overview.svg` is the drawn overview. Keep them **landscape** (about 5:2,
for example 1000 px wide) and under about 500 KB so the README stays fast on mobile. 📐

| File | Used by | Status |
| --- | --- | --- |
| `homepage.gif` | Homepage, full page | ✅ 2026-11-30 |
| `grafana.gif` | Grafana, Node Exporter Full for node-01 | ✅ 2026-11-30 |
| `prometheus.gif` | Prometheus, target health then alert rules | ✅ 2026-11-30 |
| `pihole.gif` | Pi-hole dashboard (client and domain panels blurred, link previews cropped) | ✅ 2026-11-30 |
| `truenas.png` | TrueNAS | ⬜ Not built yet |
| `opentofu.png` | OpenTofu | ⬜ Not built yet |
| `topology.png` | Architecture section | ⬜ Placeholder |
| `homelab.jpg` | Photo of the hardware, top of the README and Hardware (the original, 2467 × 1484; no location in it, no labels or serial numbers visible) | ✅ 2026-12-21 |
| `pi.jpg` | Photo of the Raspberry Pi, Hardware → Raspberry Pi (the original, 2212 × 1659; no location in it, no labels or serial numbers visible) | ✅ 2026-12-21 |

> [!IMPORTANT]
> Review every screenshot before committing it: no public IP, WireGuard
> port, MAC address, token, password, device list or photo of labels and serial numbers. The current
> GIFs show only hostnames (`node-01` …), container names and metrics.

**How they are made.** A headless browser scrolls each page and captures a frame per step; before
every frame, any text that looks like an IP or MAC address, a token or a UUID is blurred. Frames are
then joined with `ffmpeg` (4 fps, 96-colour palette, 1000 px wide). Every frame is still checked by
eye before committing.
