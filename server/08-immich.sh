#!/usr/bin/env bash
# Installs Immich: photo and video backup from your phone (like Google Photos).
# Photos are stored in /DATA/AppData/immich/library on the server.
# Web page: http://<server>:2283    Phone app: "Immich" in the App Store / Play Store.
# Uses Immich's own official setup files, downloaded fresh.
# Run on the server:  sudo bash 08-immich.sh
set -euo pipefail
if [ "$EUID" -ne 0 ]; then echo "Please run with sudo:  sudo bash $0"; exit 1; fi

APP=/DATA/AppData/immich
TZ_NAME=$(timedatectl show -p Timezone --value 2>/dev/null || true)
TZ_NAME=${TZ_NAME:-UTC}
command -v docker >/dev/null 2>&1 || { echo "Docker isn't ready. Run 06-docker-setup.sh first."; exit 1; }

mkdir -p "$APP"
cd "$APP"
if [ -f docker-compose.yml ] && [ -f .env ]; then
  echo "==> Immich settings already exist in $APP, keeping them."
else
RAM_MB=$(awk '/MemTotal/ {print int($2/1024)}' /proc/meminfo)
if [ "$RAM_MB" -lt 5500 ]; then
  echo "!! This server has about $(( (RAM_MB + 512) / 1024 )) GB of RAM. Immich asks for 6 GB or more."
  echo "   It can still work, but face and object search will be slow."
  read -rp "   Continue anyway? (y/n) " a
  [[ "$a" =~ ^[yY] ]] || exit 1
fi

echo "==> Downloading the official Immich setup files..."
curl -fsSL -o docker-compose.yml https://github.com/immich-app/immich/releases/latest/download/docker-compose.yml
curl -fsSL -o .env https://github.com/immich-app/immich/releases/latest/download/example.env

echo "==> Filling in the settings..."
set_env() {
  if grep -qE "^#? *$1=" .env; then sed -i -E "s|^#? *$1=.*|$1=$2|" .env
  else echo "$1=$2" >> .env; fi
}
set_env UPLOAD_LOCATION "$APP/library"
set_env DB_DATA_LOCATION "$APP/postgres"
set_env DB_PASSWORD "$(openssl rand -hex 16)"
set_env TZ "$TZ_NAME"
chmod 600 .env
mkdir -p "$APP/library" "$APP/postgres"
fi

echo "==> Downloading and starting Immich (the first time takes 5-15 minutes)..."
# Downloads sometimes time out, so try up to 3 times.
for try in 1 2 3; do
  if docker compose pull; then break; fi
  [ "$try" = 3 ] && { echo "!! Download keeps failing. Check the internet, then run this script again."; exit 1; }
  echo "    Download failed, trying again in 10 seconds ($try/3)..."; sleep 10
done
docker compose up -d

printf '    Waiting for the web page'
for _ in $(seq 1 120); do
  if curl -fs http://localhost:2283/api/server/ping >/dev/null 2>&1; then echo " OK"; break; fi
  printf '.'; sleep 5
done
echo
docker compose ps --format '  {{.Name}}  {{.Status}}'

IP=$(hostname -I | awk '{print $1}')
echo
echo "Done. Open Immich and create your admin account (the first account is the admin):"
echo "    at home:     http://$IP:2283"
echo "    anywhere:    http://homeserver:2283   (Tailscale on)"
echo "Phone: install the Immich app, server URL http://homeserver:2283 (with Tailscale on)."
echo "Photos are saved in $APP/library"
