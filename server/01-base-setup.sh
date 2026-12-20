#!/usr/bin/env bash
# Basic server setup: updates, useful tools, auto security updates,
# keep running with the lid closed, and a simple firewall.
# Run on the server:  sudo bash 01-base-setup.sh
set -euo pipefail
if [ "$EUID" -ne 0 ]; then echo "Please run with sudo:  sudo bash $0"; exit 1; fi

echo "==> Updating package lists and upgrading..."
apt-get update
DEBIAN_FRONTEND=noninteractive apt-get -y upgrade

echo "==> Installing useful tools..."
DEBIAN_FRONTEND=noninteractive apt-get install -y \
  curl wget git htop ncdu lm-sensors unattended-upgrades ufw

echo "==> Turning on automatic security updates..."
dpkg-reconfigure -f noninteractive unattended-upgrades

echo "==> Keeping the laptop awake when the lid is closed..."
mkdir -p /etc/systemd/logind.conf.d
cat > /etc/systemd/logind.conf.d/homelab-lid.conf <<'EOF'
[Login]
HandleLidSwitch=ignore
HandleLidSwitchExternalPower=ignore
HandleLidSwitchDocked=ignore
EOF
systemctl mask sleep.target suspend.target hibernate.target hybrid-sleep.target

echo "==> Setting up the firewall..."
# SSH first, so we never lock ourselves out.
ufw allow OpenSSH
# Anything from your home network (YOUR_HOME_SUBNET) is allowed.
ufw allow from YOUR_HOME_SUBNET
# Anything coming over Tailscale is allowed (works once Tailscale is installed).
ufw allow in on tailscale0
ufw --force enable
ufw status verbose

echo
echo "Done. Reboot once so the lid setting takes effect:  sudo reboot"
