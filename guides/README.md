# Ubuntu Homelab

Server: `youruser@YOUR_SERVER_WIFI_IP` (home Wi-Fi `YOUR_WIFI`)

## Folder layout
| Path | Runs on | What it is |
|---|---|---|
| `Homelab.bat` | Main laptop | **Double-click** for the menu (status, updates, open dashboards, reboot) |
| `windows/setup-ssh-key.ps1` | Main laptop | One-time: log in without a password, enables `ssh homelab` |
| `windows/push-scripts.ps1` | Main laptop | Copies the `server/` scripts to the server |
| `windows/config.ps1` | - | Server IP / username used by the scripts |
| `server/01-base-setup.sh` | Server | Updates, tools, auto security updates, lid-closed = stay on, firewall |
| `server/02-install-tailscale.sh` | Server | Remote access from anywhere |
| `server/03-install-cockpit.sh` | Server | Web admin page at `https://YOUR_SERVER_WIFI_IP:9090` |
| `server/04-install-casaos.sh` | Server | App store home screen at `http://YOUR_SERVER_WIFI_IP` |
| `server/05-power-failsafe.sh` | Server | Safe shutdown on low battery + Wi-Fi auto-reconnect after router outages |
| `server/06-docker-setup.sh` | Server | Gets Docker ready for the apps below |
| `server/07-pihole-docker.sh` | Server | Moves Pi-hole into its own container (`--rollback` to undo) |
| `server/08-immich.sh` | Server | Immich photo backup, port 2283 |
| `server/09-nextcloud.sh` | Server | Nextcloud cloud drive, port 8081 |
| `server/apps.sh` | Server | Status / update / restart / logs for the Docker apps |
| `server/outage-report.sh` | Server | What happened during a power cut, did everything come back |
| `server/status.sh` | Server | Health check (no sudo) |
| `server/update.sh` | Server | Install all updates |

## First-time setup (at home, both laptops on `YOUR_WIFI`)
1. Double-click `Homelab.bat` -> **8** (check connection). If it fails, turn off *client/AP isolation* on the router.
2. Menu -> **7** (set up SSH key). Type the server password once.
3. Menu -> **6** (copy scripts to the server).
4. Menu -> **1** (open terminal), then run in order:
   ```bash
   cd ~/homelab-scripts
   sudo bash 01-base-setup.sh
   sudo reboot
   ```
   reconnect, then:
   ```bash
   cd ~/homelab-scripts
   sudo bash 02-install-tailscale.sh
   sudo bash 03-install-cockpit.sh
   sudo bash 04-install-casaos.sh
   sudo bash 05-power-failsafe.sh
   ```
5. Install Tailscale on the main laptop: `winget install tailscale.tailscale` and sign in with the same account.
6. Put the server's Tailscale IP (starts with `100.`) in `windows/config.ps1` and run menu -> **7** again.
   Now the menu works from anywhere, including public Wi-Fi.

## Docker apps
Pi-hole, Immich (photo backup) and Nextcloud (cloud drive) each run in their own container.
Setup and everyday commands: **DOCKER.md**. Don't install these three from the CasaOS App Store as well.
Other ideas for later: Jellyfin (media), Vaultwarden (passwords), Uptime Kuma (monitoring).

## Links and Pi-hole
- **LINKS.md**: every web page, shared folder and terminal address (CasaOS, Pi-hole, router, Tailscale).
- **PIHOLE.md**: point an iPhone at Pi-hole, and use the Pi-hole terminal commands.

## File-sharing logins
Shared folders are password-protected (`server/smb.homelab.conf`, on UL at `/etc/samba/smb.homelab.conf`).
To give someone their own folder, follow **ADD-USER.md**.

## Power cuts
See **POWER-OUTAGE.md** for what happens and what to do.

## Safety notes
- Don't port-forward on the router. Use Tailscale for outside access.
- One laptop drive isn't a backup. Keep a second copy of anything important.
