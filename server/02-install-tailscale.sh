#!/usr/bin/env bash
# Installs Tailscale so you can reach the server from anywhere (e.g. public Wi-Fi)
# without changing router settings.
# Run on the server:  sudo bash 02-install-tailscale.sh
set -euo pipefail
if [ "$EUID" -ne 0 ]; then echo "Please run with sudo:  sudo bash $0"; exit 1; fi

echo "==> Installing Tailscale..."
curl -fsSL https://tailscale.com/install.sh | sh

echo
echo "==> Logging in. Open the link it prints (on your phone or main laptop)"
echo "    and sign in with the same account you'll use on your other devices."
tailscale up

echo
echo "Done. Your server's Tailscale address is:"
tailscale ip -4
echo "Install Tailscale on your main laptop too, then you can use that address from anywhere."
