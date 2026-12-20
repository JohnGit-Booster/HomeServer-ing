#!/usr/bin/env bash
# Moves Pi-hole from a normal install into its own Docker container.
# Same addresses afterwards: DNS YOUR_SERVER_IP, dashboard http://<server>:8080/admin.
# Your block lists, allow/deny lists and settings are carried over (Teleporter backup).
# The old install is only switched off, not deleted, so you can go back:
#   sudo bash 07-pihole-docker.sh --rollback
# If anything fails part-way, the script switches the old Pi-hole back on by itself.
# Run on the server:  sudo bash 07-pihole-docker.sh
set -Eeuo pipefail
if [ "$EUID" -ne 0 ]; then echo "Please run with sudo:  sudo bash $0"; exit 1; fi

APP=/DATA/AppData/pihole
BACKUP=/DATA/AppData/pihole-backup
ME="${SUDO_USER:-youruser}"
TZ_NAME=$(timedatectl show -p Timezone --value 2>/dev/null || true)
TZ_NAME=${TZ_NAME:-UTC}
NATIVE=0
systemctl list-unit-files pihole-FTL.service --no-legend 2>/dev/null | grep -q . && NATIVE=1

native_on() {
  [ "$NATIVE" = 1 ] || return 0
  systemctl unmask pihole-FTL >/dev/null 2>&1 || true
  if [ -f "$BACKUP/pihole.cron" ] && [ ! -f /etc/cron.d/pihole ]; then cp "$BACKUP/pihole.cron" /etc/cron.d/pihole; fi
  systemctl enable --now pihole-FTL
}

container_down() {
  if [ -f "$APP/docker-compose.yml" ]; then (cd "$APP" && docker compose down) || true; fi
}

wait_dns() {
  printf '    Waiting for Pi-hole to answer'
  for _ in $(seq 1 60); do
    if dig +short +time=2 +tries=1 @127.0.0.1 example.com 2>/dev/null | grep -qE '^[0-9.]+$'; then
      echo " OK"; return 0
    fi
    printf '.'; sleep 2
  done
  echo; echo "    Pi-hole didn't answer. Its last log lines:"
  docker logs --tail 40 pihole || true
  return 1
}

if [ "${1:-}" = "--rollback" ]; then
  echo "==> Going back to the old (non-Docker) Pi-hole..."
  container_down
  native_on
  sleep 3
  systemctl --no-pager --lines=0 status pihole-FTL || true
  echo "Done. The old Pi-hole is running again. (The Docker files are still in $APP.)"
  exit 0
fi

command -v docker >/dev/null 2>&1 || { echo "Docker isn't ready. Run 06-docker-setup.sh first."; exit 1; }
if docker ps -a --format '{{.Names}}' | grep -qx pihole; then
  echo "A 'pihole' container already exists:"
  docker ps -a --filter name=^pihole$ --format '  {{.Names}}  {{.Status}}'
  echo "Nothing to do. (To start it:  cd $APP && docker compose up -d)"
  exit 0
fi

echo "==> 1/7 Downloading the Pi-hole image and tools (the old Pi-hole still runs)..."
command -v dig >/dev/null 2>&1 || DEBIAN_FRONTEND=noninteractive apt-get install -y dnsutils
docker pull pihole/pihole:latest

echo "==> 2/7 Backing up the current Pi-hole to $BACKUP ..."
mkdir -p "$BACKUP"
ZIP=""
if [ "$NATIVE" = 1 ]; then
  STAMP=$(date +%Y%m%d-%H%M%S)
  (cd "$BACKUP" && pihole-FTL --teleporter) || echo "    (Teleporter backup failed. The full folder copy below is still made.)"
  tar -czf "$BACKUP/etc-pihole-$STAMP.tar.gz" -C /etc pihole
  if [ -f /etc/cron.d/pihole ]; then cp /etc/cron.d/pihole "$BACKUP/pihole.cron"; fi
  { ls -l /etc/resolv.conf; cat /etc/resolv.conf; } > "$BACKUP/resolv.conf.before.txt" 2>&1 || true
  ZIP=$(ls -t "$BACKUP"/*.zip 2>/dev/null | head -1 || true)
  ls -lh "$BACKUP"
else
  echo "    No normal Pi-hole install found, starting fresh."
fi

# From here on, any failure switches the old Pi-hole back on.
trap 'echo; echo "!! Something went wrong. Switching the old Pi-hole back on..."; container_down; native_on' ERR

echo "==> 3/7 Switching off the old Pi-hole (not deleting it)..."
if [ "$NATIVE" = 1 ]; then
  systemctl disable --now pihole-FTL
  # Its weekly jobs (block list update etc.) would try to start it again.
  rm -f /etc/cron.d/pihole
fi

echo "==> 4/7 Letting the server look up names by itself (not through Pi-hole)..."
if systemctl is-active --quiet systemd-resolved; then
  mkdir -p /etc/systemd/resolved.conf.d
  cat > /etc/systemd/resolved.conf.d/homelab-pihole.conf <<'EOF'
# Written by 07-pihole-docker.sh
# Port 53 belongs to the Pi-hole container, and the server itself uses
# public DNS so it keeps working even when Pi-hole is stopped.
[Resolve]
DNSStubListener=no
DNS=1.1.1.1 9.9.9.9
EOF
  ln -sf /run/systemd/resolve/resolv.conf /etc/resolv.conf
  systemctl restart systemd-resolved
else
  rm -f /etc/resolv.conf
  printf 'nameserver 1.1.1.1\nnameserver 9.9.9.9\n' > /etc/resolv.conf
fi
sleep 2
if ss -lntupH 'sport = :53' | grep -q .; then
  echo "    Something else is still using port 53:"
  ss -lntupH 'sport = :53'
  false
fi

echo "==> 5/7 Writing $APP/docker-compose.yml ..."
mkdir -p "$APP/etc-pihole"
cat > "$APP/docker-compose.yml" <<EOF
# Pi-hole in Docker. Made by 07-pihole-docker.sh
#   start:  cd $APP && docker compose up -d
#   stop:   cd $APP && docker compose down
services:
  pihole:
    container_name: pihole
    image: pihole/pihole:latest
    restart: unless-stopped
    ports:
      - "53:53/tcp"
      - "53:53/udp"
      - "8080:80/tcp"    # dashboard  http://<server>:8080/admin
      - "443:443/tcp"    # dashboard  https://<server>/admin
    environment:
      TZ: "$TZ_NAME"
      # Answer every device that can reach the server: home network AND Tailscale
      FTLCONF_dns_listeningMode: "all"
      # Inside the container the dashboard is on 80/443 (mapped to 8080/443 above)
      FTLCONF_webserver_port: "80o,443os,[::]:80o,[::]:443os"
    volumes:
      - ./etc-pihole:/etc/pihole
    cap_add:
      - SYS_NICE
EOF

echo "==> 6/7 Starting the Pi-hole container..."
cd "$APP"
docker compose up -d
wait_dns

echo "==> 7/7 Bringing over your old settings and lists..."
if [ -n "$ZIP" ]; then
  docker cp "$ZIP" pihole:/tmp/backup.zip
  if docker exec pihole pihole-FTL --teleporter /tmp/backup.zip; then
    docker exec pihole sh -c 'chown -R pihole:pihole /etc/pihole' 2>/dev/null || true
    docker restart pihole >/dev/null
    wait_dns
    echo "    Rebuilding the block list (about a minute)..."
    docker exec pihole pihole -g >/dev/null 2>&1 || echo "    (Block list update had a problem. Run it later with: pihole -g)"
  else
    echo "    !! Automatic import didn't work. Pi-hole runs with default lists for now."
    echo "       Import by hand: dashboard -> Settings -> Teleporter -> Import, file:"
    echo "       $ZIP   (copy it to your laptop with scp first)"
  fi
else
  echo "    No backup to import, Pi-hole starts with its default block list."
fi
trap - ERR

echo
echo "==> Set the dashboard password (you can reuse your old one)."
docker exec -it pihole pihole setpassword || echo "    Skipped. Later:  docker exec -it pihole pihole setpassword"

# Make the "pihole" command work like before (runs it inside the container).
ALIASES="/home/$ME/.bash_aliases"
if ! grep -q "alias pihole=" "$ALIASES" 2>/dev/null; then
  echo "alias pihole='docker exec -it pihole pihole'" >> "$ALIASES"
  chown "$ME:$ME" "$ALIASES"
fi

echo
echo "==> Test"
printf '    example.com     -> %s\n' "$(dig +short @127.0.0.1 example.com | head -1)"
printf '    doubleclick.net -> %s   (0.0.0.0 means blocked)\n' "$(dig +short @127.0.0.1 doubleclick.net | head -1)"
echo
echo "Done. Pi-hole now runs in Docker. Same DNS address, same dashboard:"
echo "    http://$(hostname -I | awk '{print $1}'):8080/admin   (or http://homeserver:8080/admin)"
echo "It answers over Tailscale too now."
echo "Log out and back in, then 'pihole status' etc. work as before (no sudo)."
echo "Something wrong?  sudo bash $0 --rollback"
