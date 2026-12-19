#!/bin/bash

# --- Cirrus VPS Auto-Deploy Script ---
# Tested on Ubuntu 24.04

set -e

echo "=== [1/5] Updating VPS System Packages ==="
git pull
sudo apt-get update -y

sudo bash ./scripts/install-docker.sh

echo "=== [2/5] Provisioning Persistent Volume Directories ==="
sudo mkdir -p /var/lib/cirrus/traefik-acme
sudo mkdir -p /var/lib/cirrus/redis
sudo mkdir -p /var/lib/cirrus/minio
sudo mkdir -p /var/lib/cirrus/db
sudo mkdir -p /var/lib/cirrus/storage-mock
sudo mkdir -p /var/lib/cirrus/postgres

# Create private data directories with the service-specific ownership required
# by the production Compose stack. Database ports stay private on its network.
sudo bash ./scripts/prepare-volumes.sh

echo "=== [3/5] Building & Launching Containers with BuildKit ==="
export DOCKER_BUILDKIT=1
export COMPOSE_DOCKER_CLI_BUILD=1
docker compose -f docker-compose.prod.yml pull || true
docker compose -f docker-compose.prod.yml up -d --build

echo "=== [4/5] Running Database Schema Sync (Prisma) ==="
# Allow backend container 5 seconds to warm up
sleep 5

# Synchronize database tables inside the running backend container
sudo docker compose -f docker-compose.prod.yml exec -T backend npx prisma db push

# Load .env if present
if [ -f .env ]; then
  set -a
  source .env
  set +a
fi

DOMAIN="${BASE_DOMAIN:-yourdomain.com}"
SERVER_IP=$(curl -s https://api.ipify.org || echo "YOUR_VPS_IP")

echo "=== [5/5] Deployment Successful! ==="
echo "Cirrus services are now online on VPS IP: $SERVER_IP"
echo "Please make sure your DNS records (@ and *) for $DOMAIN point to $SERVER_IP."
echo ""
echo "🚀 Access Points:"
echo "  • Dashboard:        https://cloud.$DOMAIN"
echo "  • Auth Gateway:     https://auth.$DOMAIN"
echo "  • Backend API:      https://api.$DOMAIN"
echo "  • Native S3 API:    https://s3.$DOMAIN"
echo "  • Object Storage:   https://storage.$DOMAIN"
echo "  • Traefik Admin:    https://admin.$DOMAIN"
echo "  • Deployed Apps:    https://<project-slug>.$DOMAIN"
