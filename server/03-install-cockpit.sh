#!/usr/bin/env bash
# Installs Cockpit: a web page to manage the server (updates, disks, users, terminal).
# Run on the server:  sudo bash 03-install-cockpit.sh
set -euo pipefail
if [ "$EUID" -ne 0 ]; then echo "Please run with sudo:  sudo bash $0"; exit 1; fi

echo "==> Installing Cockpit..."
apt-get update
DEBIAN_FRONTEND=noninteractive apt-get install -y cockpit
systemctl enable --now cockpit.socket

IP=$(hostname -I | awk '{print $1}')
echo
echo "Done. On your main laptop open:  https://$IP:9090"
echo "Log in with your normal Ubuntu username and password."
echo "(Your browser will show a security warning - click Advanced -> Continue.)"
