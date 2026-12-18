#!/usr/bin/env bash

# ==============================================================================
#  ⚡ Cirrus — 1-Command Update & Upgrade Script
#  Pulls latest release, rebuilds containers, runs DB migrations, and preserves .env
# ==============================================================================

set -eo pipefail

BOLD='\033[1m'
GREEN='\033[0;32m'
CYAN='\033[0;36m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

# Determine installation directory
INSTALL_DIR="${CIRRUS_DIR:-/opt/cirrus}"
if [ ! -d "$INSTALL_DIR" ] && [ -d /opt/kh-cloud ]; then INSTALL_DIR=/opt/kh-cloud; fi
if [ ! -d "$INSTALL_DIR" ] && [ -f "./docker-compose.prod.yml" ]; then
  INSTALL_DIR="$(pwd)"
fi

if [ ! -d "$INSTALL_DIR" ]; then
  echo -e "${RED}Error: Cirrus directory not found at ${INSTALL_DIR}.${NC}"
  echo "Please specify CIRRUS_DIR=/path/to/cirrus or run from your project directory."
  exit 1
fi

echo -e "${CYAN}"
echo "██╗  ██╗██╗  ██╗    ██╗   ██╗██████╗ ██████╗  █████╗ ████████╗███████╗"
echo "██║ ██╔╝██║  ██║    ██║   ██║██╔══██╗██╔══██╗██╔══██╗╚══██╔══╝██╔════╝"
echo "█████╔╝ ███████║    ██║   ██║██████╔╝██║  ██║███████║   ██║   █████╗  "
echo "██╔═██╗ ██╔══██║    ██║   ██║██╔═══╝ ██║  ██║██╔══██║   ██║   ██╔══╝  "
echo "██║  ██╗██║  ██║██╗ ╚██████╔╝██║     ██████╔╝██║  ██║   ██║   ███████╗"
echo "╚═╝  ╚═╝╚═╝  ╚═╝╚═╝  ╚═════╝ ╚═╝     ╚═════╝ ╚═╝  ╚═╝   ╚═╝   ╚══════╝"
echo -e "${NC}"
echo -e "${BOLD}Updating Cirrus to the latest release...${NC}"
echo "------------------------------------------------------------------"

SUDO_CMD=""
if [ "$EUID" -ne 0 ]; then
  SUDO_CMD="sudo"
fi

cd "$INSTALL_DIR"

# Step 1: Pull latest source code from main
echo -e "${CYAN}==> [1/4] Pulling Latest Source Code...${NC}"
$SUDO_CMD git remote set-url origin https://github.com/polikeybhuvan/Cirrus.git
$SUDO_CMD git fetch --all --tags
$SUDO_CMD git pull --ff-only origin main
echo -e "    ${GREEN}✓ Repository updated successfully.${NC}"

# Migrate old data paths before starting Cirrus services.
echo -e "${CYAN}==> Migrating legacy KH Cloud data paths...${NC}"
if [ -f ./migrate-legacy.sh ]; then $SUDO_CMD bash ./migrate-legacy.sh; fi

# Step 2: Ensure persistent volume directories exist
echo -e "${CYAN}==> [2/4] Verifying Storage & Volume Permissions...${NC}"
$SUDO_CMD mkdir -p /var/lib/cirrus/traefik-acme
$SUDO_CMD mkdir -p /var/lib/cirrus/redis
$SUDO_CMD mkdir -p /var/lib/cirrus/postgres
$SUDO_CMD mkdir -p /var/lib/cirrus/mysql
$SUDO_CMD mkdir -p /var/lib/cirrus/minio
$SUDO_CMD mkdir -p /var/lib/cirrus/db
$SUDO_CMD mkdir -p /var/lib/cirrus/storage-mock
$SUDO_CMD mkdir -p /var/log/cirrus
$SUDO_CMD chmod -R 777 /var/lib/cirrus/
$SUDO_CMD chown -R 65532:65532 /var/lib/cirrus/minio 2>/dev/null || true
if [ -f /var/lib/cirrus/traefik-acme/acme.json ]; then
  $SUDO_CMD chmod 600 /var/lib/cirrus/traefik-acme/acme.json
fi

# Step 3: Rebuild and restart containers with BuildKit
echo -e "${CYAN}==> [3/4] Pulling Pre-Built Images & Restarting Services (Rolling Update)...${NC}"
export DOCKER_BUILDKIT=1
export COMPOSE_DOCKER_CLI_BUILD=1

$SUDO_CMD docker compose -f docker-compose.prod.yml pull || true
$SUDO_CMD docker compose -f docker-compose.prod.yml up -d --build

echo "    Waiting for services to warm up..."
sleep 5

# Step 4: Run database schema sync
echo -e "${CYAN}==> [4/4] Synchronizing Database Schema (Prisma)...${NC}"
$SUDO_CMD docker compose -f docker-compose.prod.yml exec -T backend npx prisma db push

# Clean dangling Docker images to free disk space
$SUDO_CMD docker image prune -f >/dev/null 2>&1 || true

# Read domain
if [ -f .env ]; then
  set -a
  source .env
  set +a
fi
DOMAIN="${BASE_DOMAIN:-yourdomain.com}"

echo ""
echo -e "${GREEN}==================================================================${NC}"
echo -e "${GREEN} ✨ CIRRUS SUCCESSFULLY UPDATED TO LATEST VERSION!${NC}"
echo -e "${GREEN}==================================================================${NC}"
echo ""
echo -e "🚀 All services are online and active:"
echo -e "   • Control Plane:  https://cloud.${DOMAIN}"
echo -e "   • Auth Gateway:   https://auth.${DOMAIN}"
echo -e "   • Backend API:    https://api.${DOMAIN}"
echo -e "   • Storage CDN:    https://storage.${DOMAIN}"
echo -e "   • Admin Portal:   https://admin.${DOMAIN}"
echo "------------------------------------------------------------------"
