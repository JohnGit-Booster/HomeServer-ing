#!/usr/bin/env bash
# Installs Nextcloud: your own cloud drive (like Google Drive / OneDrive),
# with sync apps for Windows, iPhone and Android.
# Files are stored in /DATA/AppData/nextcloud/data on the server.
# Web page: http://<server>:8081
# Run on the server:  sudo bash 09-nextcloud.sh
set -euo pipefail
if [ "$EUID" -ne 0 ]; then echo "Please run with sudo:  sudo bash $0"; exit 1; fi

APP=/DATA/AppData/nextcloud
TZ_NAME=$(timedatectl show -p Timezone --value 2>/dev/null || true)
TZ_NAME=${TZ_NAME:-UTC}
command -v docker >/dev/null 2>&1 || { echo "Docker isn't ready. Run 06-docker-setup.sh first."; exit 1; }

mkdir -p "$APP"
cd "$APP"
if [ -f docker-compose.yml ]; then
  echo "Nextcloud is already set up in $APP. Starting it..."
  docker compose up -d
  exit 0
fi

echo "==> Writing the settings..."
# Every address you might type in the browser has to be on this list.
LAN_IPS=$(hostname -I | tr ' ' '\n' | grep -E '^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$' | grep -v '^172\.' | tr '\n' ' ' || true)
TS_IP=$(tailscale ip -4 2>/dev/null | head -1 || true)
TRUSTED=$(echo "localhost $(hostname) $LAN_IPS $TS_IP" | xargs)
cat > .env <<EOF
MYSQL_PASSWORD=$(openssl rand -hex 16)
MYSQL_ROOT_PASSWORD=$(openssl rand -hex 16)
TRUSTED_DOMAINS="$TRUSTED"
TZ=$TZ_NAME
EOF
chmod 600 .env

cat > docker-compose.yml <<'EOF'
# Nextcloud in Docker. Made by 09-nextcloud.sh. Passwords are in .env (same folder).
#   start:  docker compose up -d      stop:  docker compose down
services:
  db:
    image: mariadb:11.4
    container_name: nextcloud-db
    restart: unless-stopped
    command: --transaction-isolation=READ-COMMITTED --log-bin=binlog --binlog-format=ROW
    environment:
      MYSQL_ROOT_PASSWORD: ${MYSQL_ROOT_PASSWORD}
      MYSQL_PASSWORD: ${MYSQL_PASSWORD}
      MYSQL_DATABASE: nextcloud
      MYSQL_USER: nextcloud
      MARIADB_AUTO_UPGRADE: "1"
      TZ: ${TZ}
    volumes:
      - ./db:/var/lib/mysql

  redis:
    image: redis:alpine
    container_name: nextcloud-redis
    restart: unless-stopped

  app:
    image: nextcloud:stable
    container_name: nextcloud
    restart: unless-stopped
    depends_on: [db, redis]
    ports:
      - "8081:80"       # http://<server>:8081
    environment:
      MYSQL_HOST: db
      MYSQL_DATABASE: nextcloud
      MYSQL_USER: nextcloud
      MYSQL_PASSWORD: ${MYSQL_PASSWORD}
      REDIS_HOST: redis
      NEXTCLOUD_TRUSTED_DOMAINS: ${TRUSTED_DOMAINS}
      PHP_UPLOAD_LIMIT: 16G
      TZ: ${TZ}
    volumes:
      - ./html:/var/www/html
      - ./data:/var/www/html/data

  cron:
    image: nextcloud:stable
    container_name: nextcloud-cron
    restart: unless-stopped
    depends_on: [app]
    entrypoint: /cron.sh
    volumes:
      - ./html:/var/www/html
      - ./data:/var/www/html/data
EOF

# Nextcloud runs as user www-data (id 33) and needs to own its folders.
mkdir -p html data db
chown 33:33 html data
chmod 770 data

echo "==> Downloading and starting Nextcloud (a few minutes the first time)..."
docker compose pull
docker compose up -d

printf '    Waiting for the web page'
for _ in $(seq 1 90); do
  if curl -fs http://localhost:8081/status.php >/dev/null 2>&1; then echo " OK"; break; fi
  printf '.'; sleep 5
done

IP=$(hostname -I | awk '{print $1}')
occ() { docker exec -u www-data nextcloud php occ "$@"; }
echo
echo "==> Now open Nextcloud in your browser and create your admin account:"
echo "      at home:   http://$IP:8081"
echo "      anywhere:  http://homeserver:8081   (Tailscale on)"
echo "    Pick a username and password and click Install. The database is already filled in."
echo "    (It may offer 'recommended apps': skip them for now, they use a lot of memory.)"
until occ status --output=json 2>/dev/null | grep -q '"installed":true'; do
  read -rp "    Press Enter here once you see the Nextcloud dashboard... " _
done

echo "==> Finishing the setup..."
occ background:cron
occ config:system:set maintenance_window_start --type=integer --value=1
occ db:add-missing-indices >/dev/null 2>&1 || true

echo
echo "Done. Nextcloud is ready."
echo "Desktop and phone apps: https://nextcloud.com/install/#install-clients"
echo "In the app, the server address is  http://homeserver:8081  (Tailscale on)."
echo "Files are saved in $APP/data"
