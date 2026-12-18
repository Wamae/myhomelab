#!/bin/sh
# Creates CT 108 "photos" on node-01 with its folders, if it doesn't exist yet. Safe to repeat.
# Not HA and not replicated: it belongs with node-01's media. Its own disk is in the nightly backup.
# Usage: create-ct.sh <address/24> <gateway> <dns>
set -eu
ip=$1 gw=$2 dns=$3
id=108

zfs list tank/immich > /dev/null 2>&1 || zfs create -o quota=60G tank/immich
mkdir -p /tank/immich/data /tank/immich/cache
# Unprivileged container: its root is 100000 on the host
chown 100000:100000 /tank/immich /tank/immich/data /tank/immich/cache /tank/media/phone

if ! pct status $id > /dev/null 2>&1; then
  pct create $id local:vztmpl/debian-13-standard_13.6-1_amd64.tar.zst \
    --hostname photos --description "Immich photo app. Files: services/photos in the homelab repo" \
    --cores 4 --memory 3584 --swap 1024 --rootfs local-zfs:20 \
    --net0 "name=eth0,bridge=vmbr0,ip=$ip,gw=$gw" --nameserver "$dns" --searchdomain home.arpa \
    --features nesting=1,keyctl=1 --unprivileged 1 --onboot 1 --timezone Africa/Nairobi --ostype debian
fi
pct set $id --memory 3584 \
  --mp0 /tank/immich,mp=/mnt/immich,backup=0 \
  --mp1 /tank/media/phone,mp=/mnt/phone,backup=0 \
  --mp2 /tank/media/gopro,mp=/mnt/media/gopro,ro=1,backup=0 \
  --mp3 /tank/media/photos,mp=/mnt/media/photos,ro=1,backup=0 \
  --mp4 /tank/media/photos-library,mp=/mnt/media/photos-library,ro=1,backup=0
pct status $id | grep -q running || pct start $id
echo "photos: container ready"
