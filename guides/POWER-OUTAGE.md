# Power cut plan

## What happens by itself
| Time | Router / Wi-Fi | Server laptop |
|---|---|---|
| Power cuts | Off instantly. No Wi-Fi, no internet | **Keeps running on battery.** Apps still run, but nobody can reach it |
| During the cut | Off | Battery drains. With `05-power-failsafe.sh`: shuts down safely at 25% |
| Power returns | Boots in about 2-5 min | If still on: reconnects to Wi-Fi by itself (watchdog helps) |
| | | If it shut down: **stays off until you press the power button** (unless BIOS auto-on is set) |
| After boot | - | Tailscale, Cockpit and CasaOS apps start automatically |

Without the failsafe, a long cut means the battery dies suddenly. That's like pulling the
plug, and it can damage app databases (Nextcloud, Immich). The drive itself usually recovers
on its own at the next boot.

## One-time prep (do once, at home)
1. **Run the failsafe:** `sudo bash ~/homelab-scripts/05-power-failsafe.sh`
2. **Lock the server's IP:** in the router page (`http://YOUR_ROUTER_IP`), find *DHCP reservation* /
   *Static lease* / *Address reservation* and reserve `YOUR_SERVER_WIFI_IP` for the server.
   Otherwise the router may hand it a different IP after a power cut and SSH/the menu stops working.
   (Tailscale's `100.x` address never changes, so that also works.)
3. **Auto power-on (optional):** reboot the server and press the BIOS key (often F2, F10, F12, Del or Esc).
   Look for *Power On with AC*, *Wake on AC*, *AC Recovery* or *Auto Power On* and enable it.
   Not every laptop has this. Without it, press the power button after a long cut.
4. **Check battery health:** the failsafe script shows it. Below ~50%, it won't last long in a cut.
   If the battery is swollen (case bulging, trackpad lifting), stop using it.
5. **Optional upgrade:** a small *mini UPS for routers* (12V DC) keeps Wi-Fi up for hours.
   If your fibre box (ONT) is a separate unit, it needs power too.
6. **Backups:** keep a copy of important files on an external drive or another place.
   A failsafe reduces damage, but it isn't a backup.

## After a power cut
1. Wait 5 minutes for the router to fully start.
2. Double-click `Homelab.bat` -> **8** (check connection).
   - Not reachable? Check that the server laptop is on (lights/fan). If it's off, press the power button and wait 2 minutes.
   - On but still not reachable? Plug in a screen, or press the power button once (Ubuntu shuts down cleanly), then turn it on again.
3. Menu -> **p** (power-cut report): shows when power cut and came back, whether shutdown was clean, and whether all apps are running.
4. Any app not running? Start it from CasaOS (`http://YOUR_SERVER_WIFI_IP`).
