#!/usr/bin/env bash
# Quick health check of the server. No sudo needed.
# Run on the server:  bash status.sh

line() { printf '%s\n' "----------------------------------------"; }

echo "Server:   $(hostname)"
echo "IP:       $(hostname -I)"
echo "Uptime:   $(uptime -p)"
echo "Load:     $(cut -d' ' -f1-3 /proc/loadavg)"
line
echo "Memory:"
free -h | awk 'NR<=2'
line
echo "Disk space:"
df -h -x tmpfs -x devtmpfs -x squashfs -x overlay 2>/dev/null
line
for b in /sys/class/power_supply/BAT*; do
  [ -d "$b" ] || continue
  echo "Battery:  $(cat "$b/capacity")% ($(cat "$b/status"))"
done
if command -v sensors >/dev/null 2>&1; then
  T=$(sensors 2>/dev/null | grep -m1 -E '^(Package id 0|Tctl|CPU|temp1):' | grep -oE '\+[0-9.]+' | head -1)
  [ -n "$T" ] && echo "CPU temp: ${T#+} C"
fi
line
echo "Services:"
for s in ssh cockpit.socket tailscaled docker casaos; do
  if systemctl list-unit-files "$s*" --no-legend 2>/dev/null | grep -q .; then
    printf '  %-16s %s\n' "$s" "$(systemctl is-active "$s" 2>/dev/null)"
  else
    printf '  %-16s %s\n' "$s" "not installed"
  fi
done
if command -v tailscale >/dev/null 2>&1; then
  echo "  Tailscale IP:    $(tailscale ip -4 2>/dev/null || echo 'not logged in')"
fi
if command -v docker >/dev/null 2>&1; then
  line
  echo "Docker apps:"
  docker ps --format '  {{.Names}}\t{{.Status}}' 2>/dev/null \
    || echo "  (log out and back in to see them, or run: sudo docker ps)"
fi
line
UPD=$(apt list --upgradable 2>/dev/null | tail -n +2 | wc -l)
echo "Updates waiting: $UPD"
[ -f /var/run/reboot-required ] && echo "** A reboot is needed to finish updates **"
exit 0
