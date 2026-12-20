#!/usr/bin/env bash
# Gets Docker ready for the homelab apps (Pi-hole, Immich, Nextcloud).
# CasaOS already installed Docker. This checks it, adds Docker Compose if it's
# missing, lets you use "docker" without sudo, caps log sizes, and makes the
# app folder /DATA/AppData.
# Run on the server:  sudo bash 06-docker-setup.sh
set -euo pipefail
if [ "$EUID" -ne 0 ]; then echo "Please run with sudo:  sudo bash $0"; exit 1; fi
ME="${SUDO_USER:-youruser}"

echo "==> Checking Docker..."
if ! command -v docker >/dev/null 2>&1; then
  echo "    Docker not found, installing it..."
  curl -fsSL https://get.docker.com | sh
fi
systemctl enable --now docker
docker --version

echo "==> Checking Docker Compose..."
if ! docker compose version >/dev/null 2>&1; then
  apt-get update
  DEBIAN_FRONTEND=noninteractive apt-get install -y docker-compose-plugin \
    || DEBIAN_FRONTEND=noninteractive apt-get install -y docker-compose-v2
fi
docker compose version

echo "==> Installing small tools used by the next scripts (dig, openssl)..."
command -v dig >/dev/null 2>&1     || DEBIAN_FRONTEND=noninteractive apt-get install -y dnsutils
command -v openssl >/dev/null 2>&1 || DEBIAN_FRONTEND=noninteractive apt-get install -y openssl

echo "==> Letting $ME use docker without sudo..."
usermod -aG docker "$ME"

echo "==> Capping container log size (so logs can't fill the disk)..."
if [ ! -f /etc/docker/daemon.json ]; then
  cat > /etc/docker/daemon.json <<'EOF'
{
  "log-driver": "json-file",
  "log-opts": { "max-size": "10m", "max-file": "3" }
}
EOF
  systemctl restart docker
else
  echo "    /etc/docker/daemon.json already exists, leaving it as it is."
fi

echo "==> Making the app folder /DATA/AppData..."
mkdir -p /DATA/AppData

echo
echo "==> Hardware check"
RAM_GB=$(awk '/MemTotal/ {printf "%.1f", $2/1024/1024}' /proc/meminfo)
SWAP_GB=$(awk '/SwapTotal/ {printf "%.1f", $2/1024/1024}' /proc/meminfo)
echo "    RAM:  ${RAM_GB} GB   (Immich wants 6 GB or more. Pi-hole + Nextcloud need about 1.5 GB)"
echo "    Swap: ${SWAP_GB} GB"
df -h /DATA | awk 'NR==2 {print "    Free space for apps and photos: "$4" of "$2}'

echo
echo "Done. IMPORTANT: type  exit  and log in again, so 'docker' works without sudo."
echo "Next:  sudo bash 07-pihole-docker.sh"
