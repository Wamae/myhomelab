# 🔐 Security

[🏠 README](https://github.com/Wamae/myhomelab/blob/main/README.md) · [📚 All docs](README.md)

Nothing is reachable from the internet. These layers protect the lab from the inside too.

| Layer | What it does |
| --- | --- |
| 🌐 No open ports | The router forwards nothing; [remote access](remote-access.md) is Tailscale only |
| 🔑 Key-only SSH | Every PC, the Pi and every container take SSH keys, not passwords. One device is still being moved to a key |
| 🧱 Proxmox firewall | Both PCs drop everything that isn't on the list below |
| 🗝️ Central secrets | Encrypted copies in `secrets/`, made with SOPS and age |

## 🧱 What may reach the PCs

| From | Allowed |
| --- | --- |
| Home network, and Tailscale through the Pi | SSH, Proxmox web UI and consoles, ping |
| The other PC | Cluster, replication and migration traffic |
| Monitoring container | The above, plus host metrics on port 9100 |
| News digest and personal apps containers | Ping only |

Proxmox adds the SSH, web UI and cluster rules itself. Ours are in
[`services/proxmox/cluster.fw`](https://github.com/Wamae/myhomelab/blob/main/services/proxmox/cluster.fw).
Traffic to the containers is not filtered yet.

## 🗝️ Working with secrets

Run these on the Mac, from the repo:

```sh
scripts/lab-secrets check            # do the encrypted copies match the live files?
scripts/lab-secrets pull             # save the live files again, encrypted
scripts/lab-secrets edit n8n.env     # change one, then…
scripts/lab-secrets push n8n.env     # …write it to its container and restart the service
```

> ❗ The age private key opens all of them. It is never in git, so keep a copy in the password manager:
> without it the encrypted copies are useless.

## 🚑 Locked out?

| Problem | Way back in |
| --- | --- |
| SSH refuses your key on a PC | Proxmox web UI → the node → **Shell**. Delete `/etc/ssh/sshd_config.d/05-key-only.conf`, then `systemctl reload ssh` |
| SSH refuses your key in a container | On its PC: `pct enter <id>` |
| SSH refuses your key on the Pi | Screen and keyboard on the Pi, then the same steps as on a PC |
| The firewall blocks something | On that PC: `pve-firewall stop` (it comes back on the next restart) |
| The firewall blocks the web UI and SSH | Screen and keyboard on the PC, then `pve-firewall stop` |
