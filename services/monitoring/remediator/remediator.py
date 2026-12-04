"""Remediator: receives Alertmanager webhooks and runs whitelisted restarts over SSH.

Only restarts the owner approved (2026-11-30): Pi-hole, remote access (WireGuard, replaced by
Tailscale on 2026-12-04), node_exporter and Docker containers. Each target host also enforces its own whitelist through a forced SSH command
(hosts/lab-remediate), so this service cannot do anything else even if it is misused.
"""
import json
import os
import subprocess
import time
from collections import defaultdict, deque
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

# host label -> address (from .env), and what may be restarted there
HOSTS = {
    "node-01": os.environ["NODE01_IP"],
    "node-02": os.environ["NODE02_IP"],
    "node-03": os.environ["NODE03_IP"],
    "homepage": os.environ["HOMEPAGE_IP"],
    "monitoring": os.environ["MONITORING_IP"],
    "n8n": os.environ["N8N_IP"],
}
ALLOWED = {
    ("restart-unit", "node-01"): {"prometheus-node-exporter"},
    ("restart-unit", "node-02"): {"prometheus-node-exporter"},
    ("restart-unit", "node-03"): {"pihole-FTL", "tailscaled", "prometheus-node-exporter"},
    ("restart-container", "homepage"): {"homepage"},
    ("restart-container", "monitoring"): {"grafana", "pve-exporter", "blackbox"},
    ("restart-container", "n8n"): {"n8n"},
}
MAX_PER_HOUR = 3  # per target; stops restart loops on a service that keeps dying
KEY = "/keys/remediator"
history = defaultdict(deque)


def log(**fields):
    print(json.dumps({"ts": time.strftime("%Y-%m-%dT%H:%M:%S%z"), **fields}), flush=True)


def remediate(labels):
    action, host = labels.get("remediate"), labels.get("host")
    target = labels.get("container") if action == "restart-container" else labels.get("unit") or labels.get("name", "")
    target = target.removesuffix(".service")
    if target not in ALLOWED.get((action, host), set()):
        log(event="denied", action=action, host=host, target=target)
        return
    key = (action, host, target)
    now, recent = time.time(), history[key]
    while recent and now - recent[0] > 3600:
        recent.popleft()
    if len(recent) >= MAX_PER_HOUR:
        log(event="rate-limited", action=action, host=host, target=target)
        return
    recent.append(now)
    cmd = ["ssh", "-i", KEY, "-o", "BatchMode=yes", "-o", "ConnectTimeout=10",
           "-o", "StrictHostKeyChecking=accept-new", "-o", "UserKnownHostsFile=/keys/known_hosts",
           f"root@{HOSTS[host]}", f"{action} {target}"]
    try:
        r = subprocess.run(cmd, capture_output=True, text=True, timeout=60)
        log(event="ran", action=action, host=host, target=target, rc=r.returncode,
            out=(r.stdout + r.stderr).strip()[-300:])
    except subprocess.TimeoutExpired:
        log(event="timeout", action=action, host=host, target=target)


class Handler(BaseHTTPRequestHandler):
    def do_POST(self):
        if self.path != "/alert":
            self.send_response(404)
            self.end_headers()
            return
        body = json.loads(self.rfile.read(int(self.headers.get("Content-Length", 0))) or b"{}")
        self.send_response(200)
        self.end_headers()
        for alert in body.get("alerts", []):
            if alert.get("status") == "firing":
                remediate(alert.get("labels", {}))

    def do_GET(self):
        self.send_response(200 if self.path == "/health" else 404)
        self.end_headers()

    def log_message(self, *args):
        pass


if __name__ == "__main__":
    log(event="start", hosts=sorted(HOSTS))
    ThreadingHTTPServer(("0.0.0.0", 9095), Handler).serve_forever()
