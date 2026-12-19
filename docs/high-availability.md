# 🛡️ High availability

[🏠 README](https://github.com/Wamae/myhomelab/blob/main/README.md) · [📚 All docs](README.md)

Homepage (CT 100), monitoring (CT 101), n8n (CT 102) and personal apps (CT 103) are **HA resources**: if `node-02` goes off or
dies, Proxmox starts them on `node-01` by itself, and moves them back when `node-02` returns.
DocuSeal (CT 109) is one too, from 2026-12-19; its failover has not been drilled yet.

```
node-02 runs CT 100–103 ──(ZFS copy every 10 min)──► node-01 holds the copies
        │ planned shutdown: containers move first (final copy, no data lost)
        │ crash: cluster (node-01 + Pi = 2 of 3 votes) declares node-02 dead after ~2 min,
        ▼        HA starts the containers on node-01 from the last copy
node-01 runs them ── node-02 back ──► they move home to node-02 (preferred node)
```

| Setting | Value |
| --- | --- |
| HA resources | `ct:100`, `ct:101`, `ct:102`, `ct:103`, state `started`, 1 restart and 1 relocation attempt |
| Preferred node | Rule `prefer-node-02`: node-02 (priority 2), node-01 standby (priority 1), not strict |
| Shutdown policy | `migrate`: a planned shutdown of node-02 moves the containers to node-01 if it is on |
| Replication | Every 10 minutes, ~4–5 s per copy (only changes); direction follows the containers |
| Fencing | Each node's watchdog is armed: a node that loses quorum reboots itself, so a container never runs twice |

**Drills (2026-12-04)**

| Test | Result |
| --- | --- |
| Planned: `lab-power shutdown node-02` | Containers on node-01 and answering after **~56 s**, no data lost |
| Crash: node-02 powered off with no shutdown | Containers started on node-01 at +147 s, all services answering at **+167 s** (target under 5 min); Telegram alerts for node-02 delivered from node-01 |
| Return: node-02 woken | Containers moved back to node-02 automatically |

The personal apps container was added after these drills; its crash failover has not been tested yet.

**Trade-offs and rules**

- After a **crash**, containers start from the last copy: up to **10 minutes** of recent changes (graphs, n8n
  run history) can be missing. Planned moves lose nothing.
- A crash copy is taken mid-write, so an app's internal database can come up inconsistent. In the drill,
  containerd's metadata file in the n8n container was corrupt and Docker would not start; fix below.
- **Eco mode + Pi down = node-02 reboots.** With node-01 off, node-02 needs the Pi's vote. If the Pi goes
  down too, node-02 loses quorum and the watchdog reboots it. In Eco, don't reboot the Pi; switch to Full first.

**Commands** (on either node, as root)

```bash
ha-manager status                              # where each container runs, quorum, fencing
ha-manager crm-command migrate ct:101 node-01  # move by hand: Proxmox 9.2 refuses this while the CT is in
                                               # prefer-node-02; drop it from the rule first, re-add after
                                               # (it then moves home to node-02 by itself)
ha-manager rules list                          # the node-02 preference
pvesr status                                   # replication jobs, last copy, failures
```

<details>
<summary>🧯 Runbook: Docker won't start in a container after a crash failover</summary>

Symptom: the service doesn't answer, `systemctl is-active docker containerd` inside the container shows
`activating`, and `journalctl -u containerd` shows `panic: freepages: failed to get all reachable pages`.
containerd's small metadata file was caught mid-write; it holds only runtime bookkeeping (app data lives in
Docker volumes) and is rebuilt on start:

```bash
pct exec <ctid> -- sh -c 'systemctl stop docker docker.socket containerd
  D=/var/lib/containerd/io.containerd.metadata.v1.bolt; mv $D/meta.db $D/meta.db.corrupt-$(date +%F)
  systemctl start containerd docker; cd /opt/<service> && docker compose up -d'
```

</details>
