# Homelab links and addresses

_Last checked: 2026-12-20 (scanned from the Windows laptop)_

Server: **homeserver** (the Ubuntu laptop, "UL")

| How you're connected | Server address to use |
|---|---|
| At home, on `YOUR_WIFI` Wi-Fi | `YOUR_SERVER_IP` (Ethernet; `YOUR_SERVER_WIFI_IP` is the Wi-Fi backup) |
| Anywhere, with Tailscale on | `homeserver` or `YOUR_SERVER_TAILSCALE_IP` |

Tip: links with `homeserver` work both at home and away, as long as Tailscale is switched on.

## Web pages (open in a browser)

| What | At home | From anywhere (Tailscale on) | Login |
|---|---|---|---|
| **CasaOS** (home screen, app store, files) | http://YOUR_SERVER_IP | http://homeserver | Your CasaOS username and password |
| **Immich** (photo backup) | http://YOUR_SERVER_IP:2283 | http://homeserver:2283 | Your Immich account (first account = admin) |
| **Nextcloud** (cloud drive) | http://YOUR_SERVER_IP:8081 | http://homeserver:8081 | Your Nextcloud account |
| **Pi-hole** (ad blocker dashboard) | http://YOUR_SERVER_IP:8080/admin | http://homeserver:8080/admin | Pi-hole password (see the Pi-hole section below) |
| Pi-hole, secure version | https://YOUR_SERVER_IP/admin | https://homeserver/admin | Same. The browser warns "not secure": click **Advanced → Continue**. That's normal for a home server |
| Pi-hole short name | http://pi.hole:8080/admin | - | Only works on a device that uses Pi-hole for DNS |
| **Router** (home internet box) | http://YOUR_ROUTER_IP | - | Password is on the router's sticker |
| **Tailscale** (list of your devices) | https://login.tailscale.com/admin/machines | same | Your Tailscale account |
| Cockpit (server admin page) | _not installed yet_ (would be https://YOUR_SERVER_IP:9090) | | |

Note: `http://YOUR_SERVER_IP/admin` (port 80, no `:8080`) shows "Not Found", because port 80 belongs to CasaOS. Always add **:8080** for Pi-hole.

## Shared folders (Windows File Explorer)

Paste into the File Explorer address bar:

| Folder | At home | From anywhere (Tailscale on) |
|---|---|---|
| User1 Files | `\\YOUR_SERVER_IP\User1 Files` | `\\homeserver\User1 Files` (also drive **J:**) |
| User2 Files | `\\YOUR_SERVER_IP\User2 Files` | `\\homeserver\User2 Files` |
| Movies / Music / TV Shows | `\\YOUR_SERVER_IP\Movies` (etc.) | `\\homeserver\Movies` (etc.) |

On an iPhone: **Files** app → **⋯** (top right) → **Connect to Server** → `smb://YOUR_SERVER_IP` (or `smb://homeserver` with Tailscale on).

## Terminal (command line)

| What | Command (type in Windows PowerShell or Terminal) |
|---|---|
| Server terminal, at home | `ssh youruser@YOUR_SERVER_IP` |
| Server terminal, anywhere | `ssh youruser@homeserver` |
| Click-to-run menu | Double-click `guides\Homelab.bat` |

Pi-hole has no separate terminal: log in to the server like above, then type `pihole` commands. See **PIHOLE.md**.

## DNS server (for ad blocking)

| Setting | Value |
|---|---|
| DNS server, at home | `YOUR_SERVER_IP` |
| DNS server, away (via Tailscale) | `YOUR_SERVER_TAILSCALE_IP` (works once Pi-hole runs in Docker, see DOCKER.md) |

## What's running on the server (open ports)

| Port | Service |
|---|---|
| 22 | SSH (terminal) |
| 53 | Pi-hole DNS |
| 80 | CasaOS |
| 139, 445 | Shared folders (Samba) |
| 443, 8080 | Pi-hole web dashboard |
| 2283 | Immich (Docker) |
| 8081 | Nextcloud (Docker) |

Pi-hole, Immich and Nextcloud run in Docker containers. See **DOCKER.md**.

When you install a new app from CasaOS, add its link to the table at the top. CasaOS shows each app's address when you click its icon.
