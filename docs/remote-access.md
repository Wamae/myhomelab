# 🔐 Remote access (Tailscale)

[🏠 README](https://github.com/Wamae/myhomelab/blob/main/README.md) · [📚 All docs](README.md)

My ISP puts the line behind **CGNAT**, so nothing on the internet can connect *in* to the house and a
plain WireGuard port-forward never receives a packet (tested 2026-12-04). **Tailscale** works anyway:
every device connects *out*, and Tailscale's coordination service introduces them. Traffic is
end-to-end encrypted (WireGuard underneath); Tailscale only sees device names, keys and addresses.

```
📱 phone / 💻 laptop ──(Tailscale, WireGuard-encrypted)──► 🍓 homelab-pi ──► 🏠 192.168.X.X/24
                        direct, or via a Tailscale relay               (subnet router: PCs, containers, Pi-hole)
```

| Detail | Value |
| --- | --- |
| 🍓 Node | The Pi (`homelab-pi`), so remote access works even when both PCs are off |
| 🔀 Subnet router | Advertises the home LAN `192.168.X.X/24` (route approved in the admin console) |
| 🚫 DNS | Tailnet DNS points at Pi-hole (override on), so ad blocking works away from home |
| 🔑 Key expiry | Disabled for `homelab-pi`, so it never silently logs out |
| 🙊 Logging | `tailscaled` runs with `--no-logs-no-support` (no diagnostic logs to Tailscale) |
| 🚪 Open ports | **None.** No port mapping on the router (removed 2026-12-04) and the line is behind CGNAT; nothing inbound reaches the house |
| 👤 Account | One tailnet (GitHub sign-in); the free Personal plan |
| 🩺 Self-healing | If `tailscaled` stops, the remediator restarts it (see [Monitoring and alerts](monitoring.md)) |

## 🔒 HTTPS for every service (Let's Encrypt via Tailscale)

`tailscale serve` on the Pi publishes each service on the Pi's tailnet name with a **real Let's Encrypt
certificate**, renewed automatically, reachable **only from devices on the tailnet**:

| Address (`homelab-pi.<tailnet>.ts.net`) | Service |
| --- | --- |
| `https://homelab-pi.<tailnet>.ts.net` | 🏡 Homepage |
| `…:8443` | 📊 Grafana |
| `…:5678` | 🗞️ n8n |
| `…:8446` | 📸 Photos (Immich, also for its phone app) |
| `…:8447` | ✍️ DocuSeal (document signing) |
| `…:9443/admin/` | 🚫 Pi-hole |
| `…:8006` · `…:8007` | 🖥️ Proxmox `node-01` · `node-02` (no certificate warning any more) |

> ℹ️ Certificate names are published in Let's Encrypt's public Certificate Transparency logs, so the tailnet
> name and `homelab-pi` are public. Addresses, services and traffic are not.

> 🔒 **Use these addresses at home too.** The plain `http://` ones still answer on the home network for now, but
> they send passwords unencrypted, and a guest's infected phone or laptop on the Wi-Fi could read them. They are
> being closed ([roadmap](roadmap.md)).

<details>
<summary>➕ Adding a device · 🧰 changing what is served</summary>

- **New phone or laptop:** install the Tailscale app and sign in with the same GitHub account. That is all:
  routes and DNS come from the admin console.
- **See what is served:** `sudo tailscale serve status` on the Pi.
- **Add a service:** `sudo tailscale serve --bg --https=<port> http://<lan-address>:<port>`
  (use `https+insecure://…` for backends with a self-signed certificate, like Proxmox).
- **Remove one:** `sudo tailscale serve --https=<port> off`.
- Pi-hole's own web server listens on port 80 only, so port 443 on the Pi is free for Homepage.

</details>
