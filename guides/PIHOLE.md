# Pi-hole: iPhone setup and terminal

Pi-hole runs on the server (`homeserver`), in its own Docker container (see DOCKER.md). It blocks ads for any device that uses it as its **DNS server**.
Its dashboard: http://YOUR_SERVER_IP:8080/admin (see LINKS.md).

The first password is shown in `guides/pi  hole.png`. Change it to one you'll remember (step 5 below).

> **Before you start:** the server needs to keep `YOUR_SERVER_IP` forever, or the iPhone loses internet when
> the address changes. In the router (http://YOUR_ROUTER_IP), find **DHCP reservation / Static IP** and reserve
> `YOUR_SERVER_IP` for MAC address `YOUR_ETH_MAC` (the server's Ethernet adapter).

---

## 1. iPhone at home (on YOUR_WIFI Wi-Fi)

1. Open **Settings → Wi-Fi**.
2. Tap the blue **ⓘ** next to **YOUR_WIFI** (or YOUR_WIFI_5G, whichever you're on).
3. Scroll down, tap **Configure DNS**.
4. Choose **Manual**.
5. Tap the red **⊖** next to each server already listed, then **Delete**.
6. Tap **+ Add Server**, type `YOUR_SERVER_IP`.
7. Tap **Save** (top right).
8. Do the same for the other Wi-Fi name if you use both.

**Also turn these off for the home Wi-Fi only, or Safari skips Pi-hole** (same ⓘ screen as above):
- **iCloud Private Relay** → off. This switch only shows if you pay for iCloud+. Don't switch Private Relay off for your whole Apple account in Settings → [your name] → iCloud. Keep it on there so you're still protected on public Wi-Fi.
- **Limit IP Address Tracking** → off.

The DNS setting is saved for YOUR_WIFI only. On any other Wi-Fi or on mobile data, the iPhone goes back to normal by itself.

**Check it works:** in Safari open http://pi.hole:8080/admin. If the Pi-hole page loads, the iPhone is using Pi-hole.
In the dashboard, **Query Log** should show your iPhone's address.

To undo: same screen → **Configure DNS → Automatic**.

---

## 2. iPhone away from home (mobile data, other Wi-Fi), optional

The Wi-Fi setting above only works at home. To block ads everywhere, use Tailscale:

1. Install **Tailscale** from the App Store, sign in with the **same account** as the laptop. Switch it on.
2. Do **step 3** below (one-time server fix).
3. On the laptop, open https://login.tailscale.com/admin/dns
4. Under **Nameservers** → **Add nameserver → Custom** → type `YOUR_SERVER_TAILSCALE_IP` → **Save**.
5. Switch on **Override DNS servers** (it may say "Override local DNS").
6. In the Tailscale app on the iPhone, make sure **Use Tailscale DNS** is on (in its settings).

Now, whenever Tailscale is on, the iPhone (and the laptop) use Pi-hole.
If the server is off, switch Tailscale off on the phone to get internet back.

---

## 3. One-time fix: let Pi-hole answer over Tailscale

**Not needed once Pi-hole runs in Docker** (`07-pihole-docker.sh` sets this for you). The rest of this section is for the old install.

Checked 2026-12-20: Pi-hole answers at home on `YOUR_SERVER_IP`, but **ignores requests from Tailscale** (`YOUR_SERVER_TAILSCALE_IP`).
That's Pi-hole's default "local requests only" setting. Change it, either way:

**In the dashboard:** **Settings → DNS → Interface settings → Permit all origins → Save**.
(If you don't see it, flip the **Basic / Expert** switch at the top right to **Expert**.)

**Or in the terminal** (see section 4):
```bash
sudo pihole-FTL --config dns.listeningMode ALL
```

This is safe because the router doesn't forward any ports to the server, so only your home network and your Tailscale devices can reach it.

---

## Windows laptop

Windows takes an **IPv6** DNS server from the router as well, and uses it **before** Pi-hole, so ads get through.
Set both IPv4 and IPv6 by hand:

1. **Settings → Network & internet → Wi-Fi → YOUR_WIFI properties** (or **Hardware properties**).
2. Next to **DNS server assignment**, click **Edit** and choose **Manual**.
3. **IPv4** on: Preferred `YOUR_SERVER_IP`, Alternate `YOUR_SERVER_WIFI_IP`.
4. **IPv6** on: Preferred `YOUR_SERVER_IPV6` (the server's IPv6 address). Leave Alternate empty.
5. **Save**. Then open PowerShell, run `ipconfig /flushdns`, and close and reopen the browser.

**Check:** in PowerShell, `Resolve-DnsName doubleclick.net` should answer `0.0.0.0` / `::`.

If ads come back after the router or internet provider restarts, the server's IPv6 address may have changed.
Run `ip -6 addr show` on the server and use the address that starts with `2001:`.

---

## 4. The Pi-hole terminal

Pi-hole has no terminal of its own. You open the **server's** terminal and type `pihole` commands there.

**From the Windows laptop:** open PowerShell (or Windows Terminal) and type
```
ssh youruser@YOUR_SERVER_IP
```
(away from home with Tailscale on: `ssh youruser@homeserver`). Type the server password; nothing shows while you type, that's normal.
Or double-click `guides\Homelab.bat` and pick **1**.

**From the iPhone:** install a free SSH app such as **Termius**, add a host `YOUR_SERVER_IP` (or `homeserver`), username `youruser`, then the password.

**When you're done:** type `exit`.

### Useful Pi-hole commands

**Since the move to Docker: leave out `sudo`.** The `pihole` command now runs inside the container
(log out and back in once after the move). `sudo pihole ...` would talk to the old, switched-off install.
If `pihole` isn't found, use `docker exec -it pihole pihole ...` instead.
`sudo pihole -up` no longer applies: update with `bash ~/homelab-scripts/apps.sh update pihole`.

| Command | What it does |
|---|---|
| `pihole status` | Is Pi-hole running and blocking? |
| `sudo pihole setpassword` | Change the dashboard password |
| `sudo pihole disable 5m` | Pause blocking for 5 minutes (when a site breaks) |
| `sudo pihole enable` | Turn blocking back on |
| `sudo pihole -g` | Update the block lists |
| `sudo pihole -up` | Update Pi-hole itself |
| `pihole -t` | Watch DNS requests live (press **Ctrl+C** to stop) |
| `pihole -q example.com` | Is this website on a block list? |
| `sudo pihole allow example.com` | Never block this website |
| `sudo pihole deny example.com` | Always block this website |
| `sudo pihole -r` | Repair Pi-hole if something's broken |
| `pihole version` | Show versions |

**Skip typing `sudo` for Pi-hole commands** (optional, run once, then log out and back in):
```bash
sudo usermod -aG pihole youruser
```
