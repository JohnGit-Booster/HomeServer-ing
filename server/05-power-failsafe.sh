#!/usr/bin/env bash
# Power-cut failsafe. Installs two small background checks:
#  1. Battery guard (every minute): logs when power cuts / comes back, and
#     SHUTS THE SERVER DOWN SAFELY when the battery gets low, instead of
#     letting it die suddenly (sudden death can corrupt app databases).
#  2. Wi-Fi watchdog (every 2 minutes): if the router can't be reached for a
#     while (e.g. router lost power), it re-applies the network settings so the
#     server reconnects by itself when the router comes back.
# Everything is logged to /var/log/homelab-power.log
# Run on the server:  sudo bash 05-power-failsafe.sh
set -euo pipefail
if [ "$EUID" -ne 0 ]; then echo "Please run with sudo:  sudo bash $0"; exit 1; fi

# ---- Settings (change here, then run this script again) ----
SHUTDOWN_AT_PERCENT=25        # shut down safely when battery drops to this %
GATEWAY_IP=YOUR_ROUTER_IP      # your router
# -------------------------------------------------------------

cat > /etc/default/homelab-power <<EOF
SHUTDOWN_AT_PERCENT=$SHUTDOWN_AT_PERCENT
GATEWAY_IP=$GATEWAY_IP
EOF

cat > /usr/local/bin/homelab-battery-guard <<'EOF'
#!/usr/bin/env bash
. /etc/default/homelab-power
LOG=/var/log/homelab-power.log
STATE=/var/lib/homelab-power-state
log() { echo "$(date '+%F %T') $*" >> "$LOG"; }

BAT=$(ls -d /sys/class/power_supply/BAT* 2>/dev/null | head -1)
[ -n "$BAT" ] || exit 0
STATUS=$(cat "$BAT/status")
CAP=$(cat "$BAT/capacity")

ONBATT=no
[ "$STATUS" = "Discharging" ] && ONBATT=yes
PREV=$(cat "$STATE" 2>/dev/null || echo unknown)

if [ "$ONBATT" != "$PREV" ]; then
  if [ "$ONBATT" = yes ]; then
    log "POWER CUT: running on battery ($CAP%)"
  elif [ "$PREV" = yes ]; then
    log "POWER BACK: charging again ($CAP%)"
  fi
  echo "$ONBATT" > "$STATE"
fi

if [ "$ONBATT" = yes ] && [ "$CAP" -le "$SHUTDOWN_AT_PERCENT" ]; then
  log "LOW BATTERY ($CAP%): shutting down safely"
  wall "Battery at $CAP% - homelab shutting down safely now."
  echo unknown > "$STATE"
  systemctl poweroff
fi
EOF

cat > /usr/local/bin/homelab-wifi-watchdog <<'EOF'
#!/usr/bin/env bash
. /etc/default/homelab-power
LOG=/var/log/homelab-power.log
STATE=/run/homelab-wifi-fails
log() { echo "$(date '+%F %T') $*" >> "$LOG"; }

FAILS=$(cat "$STATE" 2>/dev/null || echo 0)

if ping -c 1 -W 3 "$GATEWAY_IP" >/dev/null 2>&1; then
  [ "$FAILS" -ge 3 ] && log "NETWORK BACK: router reachable again (IP: $(hostname -I | awk '{print $1}'))"
  echo 0 > "$STATE"
  exit 0
fi

FAILS=$((FAILS + 1))
echo "$FAILS" > "$STATE"
# 3 misses in a row (~6 min): router is probably off. Retry every ~20 min after that.
if [ "$FAILS" -eq 3 ] || { [ "$FAILS" -gt 3 ] && [ $((FAILS % 10)) -eq 0 ]; }; then
  log "NETWORK DOWN: router not reachable ($FAILS checks), re-applying network settings"
  netplan apply >> "$LOG" 2>&1 || true
fi
EOF

chmod +x /usr/local/bin/homelab-battery-guard /usr/local/bin/homelab-wifi-watchdog
touch /var/log/homelab-power.log

cat > /etc/systemd/system/homelab-battery-guard.service <<'EOF'
[Unit]
Description=Homelab battery guard (safe shutdown on low battery)
[Service]
Type=oneshot
ExecStart=/usr/local/bin/homelab-battery-guard
EOF
cat > /etc/systemd/system/homelab-battery-guard.timer <<'EOF'
[Unit]
Description=Run homelab battery guard every minute
[Timer]
OnBootSec=1min
OnUnitActiveSec=1min
[Install]
WantedBy=timers.target
EOF

cat > /etc/systemd/system/homelab-wifi-watchdog.service <<'EOF'
[Unit]
Description=Homelab Wi-Fi watchdog (reconnect after router outage)
[Service]
Type=oneshot
ExecStart=/usr/local/bin/homelab-wifi-watchdog
EOF
cat > /etc/systemd/system/homelab-wifi-watchdog.timer <<'EOF'
[Unit]
Description=Run homelab Wi-Fi watchdog every 2 minutes
[Timer]
OnBootSec=3min
OnUnitActiveSec=2min
[Install]
WantedBy=timers.target
EOF

systemctl daemon-reload
systemctl enable --now homelab-battery-guard.timer homelab-wifi-watchdog.timer

echo
echo "==> Installed. Current state:"
BAT=$(ls -d /sys/class/power_supply/BAT* 2>/dev/null | head -1)
if [ -n "$BAT" ]; then
  echo "  Battery: $(cat "$BAT/capacity")% ($(cat "$BAT/status")). Safe shutdown at $SHUTDOWN_AT_PERCENT%."
  if [ -f "$BAT/energy_full" ] && [ -f "$BAT/energy_full_design" ]; then
    echo "  Battery health: $(( $(cat "$BAT/energy_full") * 100 / $(cat "$BAT/energy_full_design") ))% of original capacity"
  elif [ -f "$BAT/charge_full" ] && [ -f "$BAT/charge_full_design" ]; then
    echo "  Battery health: $(( $(cat "$BAT/charge_full") * 100 / $(cat "$BAT/charge_full_design") ))% of original capacity"
  fi
else
  echo "  WARNING: no battery found - the server will switch off instantly in a power cut."
fi
systemctl list-timers 'homelab-*' --no-pager
echo
echo "Still to do by hand (see POWER-OUTAGE.md):"
echo "  - Reserve YOUR_SERVER_WIFI_IP for this laptop in the router settings"
echo "  - Check the BIOS for a 'power on when AC connected' option"
