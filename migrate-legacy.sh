#!/usr/bin/env bash
# Migrate an existing KH Cloud installation to Cirrus paths without deleting source data.
set -euo pipefail
SUDO_CMD="${SUDO_CMD:-}"
OLD_DATA="${KH_CLOUD_DATA_DIR:-/var/lib/kh-cloud}"
NEW_DATA="${CIRRUS_DATA_DIR:-/var/lib/cirrus}"
OLD_LOG="${KH_CLOUD_LOG_DIR:-/var/log/kh-cloud}"
NEW_LOG="${CIRRUS_LOG_DIR:-/var/log/cirrus}"

if [ "$OLD_DATA" = "$NEW_DATA" ]; then exit 0; fi
if [ -d "$OLD_DATA" ]; then
  # Stop legacy platform containers before copying database and object-storage files.
  for container in kh-cloud-traefik kh-cloud-postgres kh-cloud-mysql kh-cloud-mongodb kh-cloud-redis kh-cloud-minio kh-cloud-backend kh-cloud-frontend; do
    docker inspect "$container" >/dev/null 2>&1 && $SUDO_CMD docker stop "$container" >/dev/null || true
  done
  echo "Migrating legacy data from $OLD_DATA to $NEW_DATA (source is retained)."
  # Old Compose defaults become explicit so migrated database volumes authenticate.
  if [ -f .env ]; then
    for pair in "POSTGRES_USER=khclouduser" "POSTGRES_PASSWORD=khcloudpassword" "MYSQL_ROOT_PASSWORD=khcloudrootpassword" "MYSQL_USER=khclouduser" "MYSQL_PASSWORD=khcloudpassword" "MONGO_USER=khclouduser" "MONGO_PASSWORD=khcloudpassword"; do
      key=${pair%%=*}
      grep -qE "^${key}=" .env || printf '%s\n' "$pair" | $SUDO_CMD tee -a .env >/dev/null
    done
  fi
  for service in traefik-acme postgres mysql mongodb redis minio db storage-mock; do
    old="$OLD_DATA/$service"; new="$NEW_DATA/$service"
    [ -d "$old" ] || continue
    if [ -d "$new" ] && [ -n "$(find "$new" -mindepth 1 -maxdepth 1 -print -quit 2>/dev/null)" ]; then
      echo "Both legacy and Cirrus data exist for '$service'; refusing to overwrite. Resolve this data conflict before continuing." >&2
      exit 1
    fi
    $SUDO_CMD mkdir -p "$new"
    if command -v rsync >/dev/null 2>&1; then $SUDO_CMD rsync -a "$old/" "$new/"; else $SUDO_CMD cp -a "$old/." "$new/"; fi
  done
fi
if [ -d "$OLD_LOG" ]; then
  $SUDO_CMD mkdir -p "$NEW_LOG"
  if command -v rsync >/dev/null 2>&1; then $SUDO_CMD rsync -a "$OLD_LOG/" "$NEW_LOG/"; else $SUDO_CMD cp -an "$OLD_LOG/." "$NEW_LOG/"; fi
fi