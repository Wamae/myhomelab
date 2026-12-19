# 🚀 Deploying changes

[🏠 README](https://github.com/Wamae/myhomelab/blob/main/README.md) · [📚 All docs](README.md)

Change a file in the repo, run one command, and [OpenTofu](https://opentofu.org) puts it on the right machines.

> ℹ️ So far the daily security check, the backup drive with the NAS shares, the [photo app](photos.md), the [smart-device Wi-Fi](smart-wifi.md) and [DocuSeal](services.md) are deployed this way. The other services move over one at a time; until
> then, copy their files from [`services/`](https://github.com/Wamae/myhomelab/tree/main/services) by hand.

## ⚡ The commands

Run these on the Mac, from the repo:

| Command | What it does |
| --- | --- |
| `just check` | Formatting, syntax and unit tests. Touches no machine |
| `just plan` | Shows what a deploy would change |
| `just deploy` | Checks, shows the plan, asks for a `yes`, deploys, then tests the result |
| `just verify` | Tests what is already deployed |
| `just scan` | Runs the security check now and sends the report to Telegram |

```mermaid
graph LR
    A["✏️ Change a file"] --> B["🧪 just check<br/>format, lint, tests"] --> C["📋 Plan"] --> D{"yes?"}
    D -->|yes| E["🏗️ OpenTofu<br/>over SSH"] --> F["✅ just verify"]
    D -->|no| G["Nothing changes"]
```

## 🧱 How it is put together

| Where | What |
| --- | --- |
| [`justfile`](https://github.com/Wamae/myhomelab/blob/main/justfile) | The pipeline |
| [`infra/`](https://github.com/Wamae/myhomelab/tree/main/infra) | What goes where, in OpenTofu |
| `services/<name>/` | The app's own files, installers and tests |
| `private/tofu/` | Real addresses and OpenTofu's state. Never in git |

- **It runs on the Mac, not on GitHub.** The lab has no open ports, so GitHub can't reach it, and it shouldn't hold
  keys to it.
- **Machines must prove who they are.** Each SSH host key is pinned, so a deploy stops if an address answers with a
  different key.
- **Downloads are pinned** to a version and a hash. OpenTofu needs no plugins for this.
- **No secrets in the state.** It holds file hashes and addresses. Secrets go through
  [`scripts/lab-secrets`](security.md).

## 🆕 On a new Mac

1. `brew install opentofu just sops age shellcheck`
2. Copy [`infra/homelab.tfvars.example`](https://github.com/Wamae/myhomelab/blob/main/infra/homelab.tfvars.example) to
   `private/tofu/homelab.tfvars` and fill it in.
3. Restore the SSH keys, the age key and `private/` from your backup.
4. `just plan`. Without the old state it wants to create everything again, which is safe: the installers can be repeated.

## ⚠️ Good to know

- OpenTofu notices changes in the **repo**, not edits made directly on a machine. To put a machine back, find the name with
  `tofu -chdir=infra state list`, then run
  `tofu -chdir=infra apply -var-file=../private/tofu/homelab.tfvars -replace='<name>'`.
- `tofu destroy` only empties the state. It doesn't uninstall anything.
- To go back to an earlier version, `git revert` the change and run `just deploy`.
