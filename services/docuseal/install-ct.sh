#!/bin/sh
# Runs inside CT 109: Docker, then DocuSeal from /opt/docuseal. Safe to repeat.
# Usage: install-ct.sh <address signing links use, e.g. homelab-pi.<tailnet>.ts.net:8447>
set -eu
host=$1
cd /opt/docuseal
if ! command -v docker > /dev/null; then
  apt-get update -q > /dev/null
  DEBIAN_FRONTEND=noninteractive apt-get install -y -q --no-install-recommends docker.io docker-cli docker-compose > /dev/null
fi
[ -s .env ] || (umask 077; sed "s/^HOST=.*/HOST=$host/" .env.example > .env)
mkdir -p data
docker compose pull -q
docker compose up -d --remove-orphans
echo "docuseal: started"
