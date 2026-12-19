#!/bin/sh
# Creates CT 109 "docuseal" on node-02 if it doesn't exist yet, with a standby copy on node-01 and
# failover like the other services. Safe to repeat. Usage: create-ct.sh <address/24> <gateway> <dns>
set -eu
ip=$1 gw=$2 dns=$3
id=109

if ! pct status $id > /dev/null 2>&1; then
  pct create $id local:vztmpl/debian-13-standard_13.6-1_amd64.tar.zst \
    --hostname docuseal --description "DocuSeal document signing. Files: services/docuseal in the homelab repo" \
    --cores 2 --memory 1024 --swap 512 --rootfs local-zfs:8 \
    --net0 "name=eth0,bridge=vmbr0,ip=$ip,gw=$gw" --nameserver "$dns" --searchdomain home.arpa \
    --features nesting=1,keyctl=1 --unprivileged 1 --onboot 1 --timezone Africa/Nairobi --ostype debian
fi
pct status $id | grep -q running || pct start $id

# A standby copy on node-01 every 10 minutes, and failover there if node-02 dies
pvesr status --guest $id 2>/dev/null | grep -q "^$id-0" || pvesr create-local-job $id-0 node-01 --schedule '*/10'
ha-manager config | grep -q "^ct:$id\$" ||
  ha-manager add ct:$id --state started --max_restart 1 --max_relocate 1 --comment "DocuSeal: fail over to node-01"
rule=prefer-node-02
current=$(awk -v r="node-affinity: $rule" '$0 == r {f=1; next} f && /^[^\t]/ {f=0} f && $1 == "resources" {print $2}' /etc/pve/ha/rules.cfg)
[ -n "$current" ] || { echo "docuseal: HA rule $rule not found" >&2; exit 1; }
case ",$current," in
  *,ct:$id,*) ;;
  *) ha-manager rules set node-affinity $rule --resources "$current,ct:$id" ;;
esac
echo "docuseal: container ready"
