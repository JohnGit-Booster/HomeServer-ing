# Ubuntu homelab on an old laptop

Scripts and beginner-friendly guides for turning an old laptop into a home server:

- **Ubuntu Server**, kept awake with the lid closed, with a power-cut failsafe (safe shutdown on low battery)
- **Tailscale** for remote access from anywhere, with no port forwarding
- **CasaOS** home screen and **Samba** shared folders with per-person logins
- **Docker** apps, one container each: **Pi-hole** (ad blocking), **Immich** (phone photo backup), **Nextcloud** (cloud drive)
- A **Windows menu** (`guides/Homelab.bat`) for status, updates, opening the apps and rebooting, without typing commands

## Layout

| Folder | What's in it |
|---|---|
| `guides/` | Step-by-step guides. Start with `guides/README.md`, then `guides/DOCKER.md` |
| `server/` | Bash scripts that run on the server, numbered in setup order (`sudo bash 01-...`) |
| `windows/` | PowerShell menu and helpers for the Windows laptop (`config.ps1` holds the server address) |

## Placeholders: fill in your own values

Private details were removed from this copy. Replace these with your own before using it:

| Placeholder | Meaning |
|---|---|
| `homeserver` | The server's hostname |
| `youruser` | Your Linux username on the server |
| `YourName` | Your Windows user folder name |
| `YOUR_SERVER_IP` | The server's home-network address (Ethernet). Reserve it in the router |
| `YOUR_SERVER_WIFI_IP` | The server's Wi-Fi address (backup connection) |
| `YOUR_ROUTER_IP` | Your router's address |
| `YOUR_HOME_SUBNET` | Your home network range, in the form network/24 |
| `YOUR_LAPTOP_IP`, `YOUR_DEVICE_IP` | Other devices on the home network |
| `YOUR_SERVER_TAILSCALE_IP` | The server's Tailscale address (starts with 100.) |
| `YOUR_SERVER_IPV6`, `YOUR_ROUTER_IPV6` | IPv6 addresses of the server and router |
| `YOUR_ETH_MAC`, `YOUR_ETH_INTERFACE` | The server's Ethernet adapter MAC address and interface name |
| `YOUR_WIFI`, `YOUR_WIFI_5G` | Your home Wi-Fi names |
| `User1`, `User2`, `User3` | People with their own shared folder (`User1 Files` ...) |

The scripts that need real values are `windows/config.ps1`, `server/01-base-setup.sh`,
`server/05-power-failsafe.sh`, `server/outage-report.sh` and `server/smb.homelab.conf`.
Most other scripts detect addresses by themselves.

## Safety

- Don't port-forward these services on the router. Use Tailscale.
- One drive isn't a backup. Keep a second copy of photos and files.
- `.githooks/pre-commit` blocks commits that look like they contain IP or MAC addresses, Tailscale names
  or emails. Turn it on after cloning: `git config core.hooksPath .githooks`
