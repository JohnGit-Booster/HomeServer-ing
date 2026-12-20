#!/usr/bin/env bash
# Installs all updates and cleans up.
# Run on the server:  sudo bash update.sh
set -euo pipefail
if [ "$EUID" -ne 0 ]; then echo "Please run with sudo:  sudo bash $0"; exit 1; fi

apt-get update
DEBIAN_FRONTEND=noninteractive apt-get -y full-upgrade
apt-get -y autoremove
apt-get -y autoclean

echo
if [ -f /var/run/reboot-required ]; then
  echo "Updates installed. A reboot is needed:  sudo reboot"
else
  echo "Updates installed. No reboot needed."
fi
