#!/usr/bin/env bash

# Create the host paths used by docker-compose.prod.yml with restrictive
# directory permissions and ownership matching the service images.
set -euo pipefail

DATA_DIR="${CIRRUS_DATA_DIR:-/var/lib/cirrus}"
LOG_DIR="${CIRRUS_LOG_DIR:-/var/log/cirrus}"

ensure_dir() {
  local path="$1" owner="$2" group="$3" mode="$4"
  install -d -o "$owner" -g "$group" -m "$mode" "$path"
}

ensure_dir "$DATA_DIR" root root 0755
ensure_dir "$DATA_DIR/traefik-acme" root root 0700
ensure_dir "$DATA_DIR/postgres" 70 70 0700
ensure_dir "$DATA_DIR/mysql" 999 999 0700
ensure_dir "$DATA_DIR/mongodb" 999 999 0700
ensure_dir "$DATA_DIR/redis" 999 1000 0700
ensure_dir "$DATA_DIR/minio" 65532 65532 0700

# The backend image currently runs as root. Keep its database and uploaded
# application/environment files private to root on the host.
ensure_dir "$DATA_DIR/db" root root 0700
ensure_dir "$DATA_DIR/storage-mock" root root 0700
ensure_dir "$LOG_DIR" root root 0700

if [ ! -e "$DATA_DIR/traefik-acme/acme.json" ]; then
  install -o root -g root -m 0600 /dev/null "$DATA_DIR/traefik-acme/acme.json"
else
  chmod 0600 "$DATA_DIR/traefik-acme/acme.json"
fi
