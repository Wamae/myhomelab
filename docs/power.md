# ⚡ Turning the lab on and off

[🏠 README](https://github.com/Wamae/myhomelab/blob/main/README.md) · [📚 All docs](README.md)

The Pi (`node-03`) is **always on**. It switches the two PCs on with Wake-on-LAN and off with a graceful
shutdown, using one command: **`lab-power`**. You can run it from anywhere.

## 🚀 Quick start

| Where you are | Steps |
| --- | --- |
| 📱 **Phone, away from home** | 1. Open the Tailscale app → **Connected**. 2. Open an SSH app (Termux, JuiceSSH) → connect to `<user>@192.168.X.X` (the Pi). 3. Run a command below. |
| 💻 **Laptop, away from home** | 1. Tailscale connected. 2. `ssh <user>@192.168.X.X`. 3. Run a command below. |
| 🏠 **At home** | `ssh <user>@192.168.X.X` (no Tailscale needed), then run a command below. |

```bash
lab-power status    # what is on right now
lab-power full      # switch everything on
lab-power eco       # services node only (saves power)
lab-power off       # only the Pi stays on
```

## 📋 All commands

| Command | What it does | Typical time |
| --- | --- | --- |
| `lab-power status` | Each PC: on or off, uptime, quorum, running containers | instant |
| `lab-power full` | **Full** mode: both PCs on | about 2 min until every service answers |
| `lab-power eco` | **Eco** mode: `node-02` on, `node-01` off | about 30 s to switch `node-01` off |
| `lab-power off` | **Off** mode: both PCs off, only the Pi stays on | about 30 s per PC |
| `lab-power wake node-01` · `node-02` · `all` | Wake one or both PCs and wait until they answer | 35–50 s per PC |
| `lab-power shutdown node-01` · `node-02` · `all` | Graceful shutdown; with HA, containers on node-02 **move to node-01** if it is on, otherwise they stop cleanly | about 30 s per PC |

`lab-power` asks for your password once (it runs with `sudo`). It waits and reports each step, for example:

```text
$ lab-power full
11:58:54  node-02: already on
11:58:55  node-01: sending Wake-on-LAN
11:59:39  node-01: on and answering after 43 s
11:59:39  mode full: done
```

## 🔋 What runs in each mode

| Service | Full | Eco | Off |
| --- | :-: | :-: | :-: |
| 🚫 Pi-hole (DNS for the house) | ✅ | ✅ | ✅ |
| 🔐 Tailscale remote access | ✅ | ✅ | ✅ |
| 🗳️ Pi quorum vote | ✅ | ✅ | ✅ |
| 🏡 Homepage, 📊 Grafana, 🔥 Prometheus, 🚨 alerts | ✅ | ✅ | ❌ |
| 🗞️ n8n news digest (07:00 and 19:00) | ✅ | ✅ | ❌ (no digest) |
| 🖥️ `node-01` (storage node, replicas) | ✅ | ❌ | ❌ |

Eco keeps everything that matters day to day; Off is for when the PCs are not needed at all.

## ⚠️ Good to know

- **Never pull the power on a PC.** Use `lab-power shutdown`, so containers and ZFS stop cleanly.
- **Keep the Pi on.** It is DNS for the whole house, remote access and the cluster's third vote. Only if
  it really has to go off: `sudo poweroff` on the Pi, at home, after the PCs are off.
- **After a power cut the PCs stay off** (the BIOS "power on after power loss" setting is not used). When
  power is back and the Pi is up, run `lab-power full`.
- **No alert storm.** A planned shutdown silences that PC's alerts in Alertmanager; waking it removes the
  silence. In Off mode Alertmanager itself is off, so nothing is sent.
- **Cluster stays healthy in Eco.** One PC plus the Pi still have 2 of 3 votes. **Don't reboot the Pi in Eco**:
  node-02 would lose quorum and HA's watchdog would reboot it. Switch to Full first.

## 🧯 If `lab-power` does not work

| Problem | Fallback |
| --- | --- |
| A PC does not wake | Check `lab-power status` again after a minute; then press its power button briefly |
| A PC does not shut down | Proxmox web UI (`https://homelab-pi.<tailnet>.ts.net:8006` or `:8007`) → select the node → **Shutdown** |
| Nothing answers over SSH | At home: plug in a screen and keyboard, or press the power button **briefly** (graceful shutdown). Hold it only as a last resort |
| The Pi is unreachable | Remote access and DNS are down too; it needs hands on site (power cycle the Pi) |

## 🛡️ How it is secured

- The Pi's power key (`/etc/lab-power/id_ed25519`) is locked on each PC to the forced command
  `lab-power-agent`, which accepts only `status` and `shutdown`, and only from the Pi's address. Anything
  else is refused and logged (`journalctl -t lab-power` on the PC).
- Wake-on-LAN magic packets are sent from the Pi on the home network; nothing is exposed to the internet.
- Files: [`services/power/`](https://github.com/Wamae/myhomelab/tree/main/services/power) (`lab-power`, `lab-power-agent`, `hosts.conf.example`).
- **Tested 2026-12-04:** cold start from full power-off (PCs up in 34 s and 50 s, all services in 111 s),
  `eco` → `full` (node-01 off in 29 s, back in 43 s), and `lab-power` run from the phone over Tailscale.
