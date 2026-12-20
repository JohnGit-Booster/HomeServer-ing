#!/usr/bin/env bash
# Run after a power cut to see what happened and whether everything came back.
# Run on the server:  sudo bash outage-report.sh   (works without sudo, but shows less)

line() { echo "----------------------------------------"; }

echo "Server up since: $(uptime -s)  ($(uptime -p))"
line
echo "Power / network events (latest 15):"
if [ -s /var/log/homelab-power.log ]; then
  tail -n 15 /var/log/homelab-power.log | sed 's/^/  /'
else
  echo "  none logged yet (install with: sudo bash 05-power-failsafe.sh)"
fi
line
echo "Did the previous shutdown happen cleanly?"
PREV=$(journalctl -b -1 -n 80 --no-pager 2>/dev/null)
if [ -z "$PREV" ]; then
  echo "  No record of a previous boot (needs sudo, or first boot)."
elif echo "$PREV" | grep -qE "Journal stopped|systemd-shutdown|Reached target.*(Power-Off|Power Off|Reboot|Shutdown)"; then
  echo "  Yes - it shut down properly."
else
  echo "  NO - it switched off suddenly (battery died or was unplugged)."
  echo "  Apps usually recover, but check them in CasaOS."
fi
line
echo "Network:"
. /etc/default/homelab-power 2>/dev/null
GW=$GATEWAY_IP; [ -n "$GW" ] || GW=YOUR_ROUTER_IP
echo "  IP now: $(hostname -I)"
if ping -c 1 -W 3 "$GW" >/dev/null 2>&1; then echo "  Router ($GW): reachable"; else echo "  Router ($GW): NOT reachable"; fi
if ping -c 1 -W 3 1.1.1.1 >/dev/null 2>&1; then echo "  Internet: working"; else echo "  Internet: NOT working"; fi
if command -v tailscale >/dev/null 2>&1; then
  echo "  Tailscale: $(tailscale ip -4 2>/dev/null || echo 'not connected')"
fi
line
echo "Apps (Docker containers):"
if command -v docker >/dev/null 2>&1 && docker ps >/dev/null 2>&1; then
  docker ps -a --format '  {{.Names}}: {{.Status}}'
  NOAUTO=$(docker inspect -f '{{.Name}} {{.HostConfig.RestartPolicy.Name}}' $(docker ps -aq) 2>/dev/null | awk '$2=="no" || $2=="" {print $1}' | tr -d '/')
  if [ -n "$NOAUTO" ]; then
    echo "  These apps will NOT restart by themselves after a power cut:"
    echo "$NOAUTO" | sed 's/^/    - /'
  else
    echo "  All apps are set to restart automatically."
  fi
elif command -v docker >/dev/null 2>&1; then
  echo "  Run with sudo to see apps."
else
  echo "  Docker not installed yet."
fi
