# The deploy pipeline. It runs on the Mac: GitHub can't reach the lab (no open ports), and
# should not hold keys to it.
tofu := "tofu -chdir=infra"
vars := "-var-file=../private/tofu/homelab.tfvars"

default:
    @just --list

# Formatting, syntax and unit tests. Touches no machine.
check:
    {{tofu}} init -input=false > /dev/null
    {{tofu}} fmt -check -recursive
    {{tofu}} validate
    shellcheck scripts/lab-secrets services/security-scan/lab-scan-agent services/security-scan/*.sh services/backup/*.sh services/photos/*.sh services/smart-wifi/*.sh services/docuseal/*.sh
    cd services/security-scan && PYTHONDONTWRITEBYTECODE=1 python3 -m unittest -q test_lab_scan
    just test-n8n

# Unit tests for the n8n digest code (needs node; installs luxon on first run)
test-n8n:
    cd services/n8n/tests && npm ci --silent --no-audit --no-fund && node --test

# Show what a deploy would change
plan: check
    {{tofu}} plan {{vars}}

# Check, show the plan, ask, apply, then test the result
deploy: check
    {{tofu}} apply {{vars}}
    scripts/lab-secrets push scan-token
    just verify

# Is what was deployed working?
verify:
    scripts/on-pi sudo lab-scan --check
    scripts/on-pi systemctl is-active lab-scan.timer

# Run the security scan now and send the report to Telegram
scan:
    scripts/on-pi sudo systemctl start lab-scan
