#!/bin/sh
# Runs inside CT 108: Docker, then Immich from /opt/photos. Safe to repeat.
set -eu
cd /opt/photos
if ! command -v docker > /dev/null; then
  apt-get update -q > /dev/null
  DEBIAN_FRONTEND=noninteractive apt-get install -y -q --no-install-recommends docker.io docker-cli docker-compose > /dev/null
fi
if [ ! -s .env ]; then
  pw=$(head -c 32 /dev/urandom | base64 | tr -dc 'A-Za-z0-9' | head -c 32)
  (umask 077; sed "s/^DB_PASSWORD=.*/DB_PASSWORD=$pw/" .env.example > .env)
fi
mkdir -p /mnt/immich/data /mnt/immich/cache
docker compose pull -q
docker compose up -d --remove-orphans
echo "photos: immich started"
