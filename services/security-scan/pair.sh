#!/bin/sh
# Run by OpenTofu on the Mac: gives a PC the Pi's public scan key.
set -eu
: "${PI:?}" "${PI_KEY:?}" "${PC:?}" "${PC_KEY:?}"
opts="-o BatchMode=yes -o IdentitiesOnly=yes -o ConnectTimeout=10"
# shellcheck disable=SC2086
pub=$(ssh -n $opts -i "$PI_KEY" "$PI" sudo cat /etc/lab-scan/ssh_key.pub)
# shellcheck disable=SC2086
ssh -n $opts -i "$PC_KEY" "$PC" "sh /root/lab-scan-install.sh '${PI#*@}' '$pub'"
