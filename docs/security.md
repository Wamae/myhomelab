# 🔐 Security

[🏠 README](https://github.com/Wamae/myhomelab/blob/main/README.md) · [📚 All docs](README.md)

Nothing is reachable from the internet. These layers protect the lab from the inside too.

| Layer | What it does |
| --- | --- |
| 🌐 No open ports | The router forwards nothing; [remote access](remote-access.md) is Tailscale only |
| 🔑 Key-only SSH | Every PC, the Pi and every container take SSH keys, not passwords |
| 🧱 Proxmox firewall | Both PCs drop everything that isn't on the list below |
| 🗝️ Central secrets | Encrypted copies in `secrets/`, made with SOPS and a post-quantum age key |
| 🔎 Daily security check | Looks for known vulnerabilities in everything that runs here, and reports to Telegram |

## 🧱 What may reach the PCs

| From | Allowed |
| --- | --- |
| Home network, and Tailscale through the Pi | SSH, Proxmox web UI and consoles, ping |
| The other PC | Cluster, replication and migration traffic; node-02 may also write its backups to node-01 (NFS, port 2049) |
| Home network, and Tailscale through the Pi, to node-01 | The NAS shares (Samba, port 445), user `media` |
| Monitoring container | The above, plus host metrics on port 9100 |
| News digest, personal apps, photo app and DocuSeal containers | Ping only |

Proxmox adds the SSH, web UI and cluster rules itself. Ours are in
[`services/proxmox/cluster.fw`](https://github.com/Wamae/myhomelab/blob/main/services/proxmox/cluster.fw), plus node-01's own
[`services/backup/host.fw`](https://github.com/Wamae/myhomelab/blob/main/services/backup/host.fw).
Traffic to the containers is not filtered yet.

Smart devices are on a [Wi-Fi network of their own](smart-wifi.md) that reaches only the internet.

## 🔎 Daily security check

Every day at **08:00** the Pi compares what is installed with the known vulnerabilities and sends one Telegram message:
what attackers are already using, what is new since yesterday, where the problems are, and which apps have updates.
**It only reports.** Installing updates stays a decision.

| Checked | How |
| --- | --- |
| Both PCs, the Pi and every running container | Their Debian package lists |
| Every Docker image in use | The packages inside it |
| Pi-hole, Tailscale and the main apps | The project's own security advisories on GitHub |

- **The list of what is installed stays at home.** [Grype and Syft](https://github.com/anchore/grype) run on the Pi and
  download the vulnerability database. GitHub only sees which projects are looked up.
- **Little access.** The scanner has its own user on the Pi. Its SSH key can only ask a PC for package lists and images.
- **Counting.** "Serious" means critical or high, with an update that fixes it. Many of these can't be used against this
  lab, so treat the number as a to-do list, not as an alarm.
- **Debian has the last word.** If Debian says its own package isn't affected, the report doesn't raise the alarm, even
  when others are under attack.
- **Blind spots.** Proxmox's own packages (the report only counts waiting updates), the Raspberry Pi kernel, containers
  that are switched off, the router, and mistakes in settings.

Run it now with `just scan`. If it fails, Telegram says so, and the reason is in `journalctl -u lab-scan` on the Pi.
Code: [`services/security-scan/`](https://github.com/Wamae/myhomelab/tree/main/services/security-scan), deployed with [OpenTofu](deploying.md).

## 🗝️ Working with secrets

The age key is the post-quantum kind. The `age1pq…` in [`.sops.yaml`](https://github.com/Wamae/myhomelab/blob/main/.sops.yaml)
means each file's key is locked with ML-KEM-768, the post-quantum standard, combined with the classic X25519. An attacker
would have to break both, so copying the files today and decrypting them with a quantum computer later doesn't work.
The secrets themselves are encrypted with AES-256, which stays safe against quantum computers.

Run these on the Mac, from the repo:

```sh
scripts/lab-secrets check            # do the encrypted copies match the live files?
scripts/lab-secrets pull             # save the live files again, encrypted
scripts/lab-secrets edit n8n.env     # change one, then…
scripts/lab-secrets push n8n.env     # …write it to its container and restart the service
```

> 💡 The Telegram token is used in more than one place. After changing it, push both `telegram-token` and `scan-token`, and
> update it in n8n.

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
