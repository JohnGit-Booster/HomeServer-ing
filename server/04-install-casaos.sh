#!/usr/bin/env bash
# Installs CasaOS: a friendly home screen with a one-click app store
# (Nextcloud, Immich, Jellyfin, ...). Also installs Docker.
# Run on the server:  sudo bash 04-install-casaos.sh
set -euo pipefail
if [ "$EUID" -ne 0 ]; then echo "Please run with sudo:  sudo bash $0"; exit 1; fi

echo "==> Installing CasaOS (this can take several minutes)..."
curl -fsSL https://get.casaos.io | bash

IP=$(hostname -I | awk '{print $1}')
echo
echo "Done. On your main laptop open:  http://$IP"
echo "Create your CasaOS account there, then install apps from the App Store."
