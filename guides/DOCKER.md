# Docker apps: Pi-hole, Immich, Nextcloud

Each app runs in its own **container**, a sealed box with everything it needs. If one breaks,
the others keep running, and you can update or remove one without touching the rest.

| App | What it does | Web page (Tailscale on) | At home |
|---|---|---|---|
| **Pi-hole** | Ad blocker for the whole network | http://homeserver:8080/admin | http://YOUR_SERVER_IP:8080/admin |
| **Immich** | Phone photo and video backup (like Google Photos) | http://homeserver:2283 | http://YOUR_SERVER_IP:2283 |
| **Nextcloud** | Your own cloud drive (like Google Drive) | http://homeserver:8081 | http://YOUR_SERVER_IP:8081 |

**Tailscale stays as it is, outside Docker.** It's the way in to all the containers. If it were in
a container and Docker stopped, you'd lose remote access just when you need it to fix things.

Everything is stored under `/DATA/AppData/<app>` on the server:

| Folder | What's in it |
|---|---|
| `/DATA/AppData/pihole` | Pi-hole settings and block lists |
| `/DATA/AppData/pihole-backup` | Backup of the old Pi-hole, made before the move |
| `/DATA/AppData/immich/library` | **Your photos and videos** |
| `/DATA/AppData/nextcloud/data` | **Your Nextcloud files** |

Don't also install Pi-hole, Immich or Nextcloud from the CasaOS App Store: they'd fight over the same ports.
CasaOS may still list these containers. Manage them with `apps.sh` (below), not with CasaOS.

---

## Setup, one step at a time

Do this at home, with the laptop on `YOUR_WIFI`. Each step tells you what you should see.

### Step 0: SSH key (one time, saves typing the password every time)
Double-click `guides\Homelab.bat`, choose **7**, type the server password once.

### Step 1: copy the scripts to the server
Menu **6**. You should see a list ending in `apps.sh`, `06-docker-setup.sh` ... `09-nextcloud.sh`.

(No SSH key? In PowerShell, in the `Ubuntu_homelab` folder:
`scp server\*.sh youruser@homeserver:~/homelab-scripts/`)

### Step 2: get Docker ready
Menu **1** (opens the server terminal), then:
```bash
cd ~/homelab-scripts
sudo bash 06-docker-setup.sh
```
At the end it shows how much RAM the server has. **Take a photo of that part.**
Then type `exit` and open menu **1** again (this logs you in fresh, so `docker` works without sudo).

### Step 3: move Pi-hole into Docker
```bash
cd ~/homelab-scripts
sudo bash 07-pihole-docker.sh
```
- Ad blocking (and internet on devices that use Pi-hole) stops for a minute or two while it switches.
- Near the end it asks for a **new dashboard password** (you can reuse the old one). Nothing shows while you type.
- At the end you should see `doubleclick.net -> 0.0.0.0`. That means blocking works.
- If anything fails, it switches the old Pi-hole back on by itself.

To go back to the old Pi-hole at any time: `sudo bash 07-pihole-docker.sh --rollback`

After the move, Pi-hole **also answers over Tailscale**, so step 2 of PIHOLE.md (ad blocking away from home) works.

### Step 4: Immich (photos)
```bash
sudo bash 08-immich.sh
```
Takes 5-15 minutes the first time (it downloads about 2 GB). Then:
1. On the laptop open http://homeserver:2283 and click **Getting Started**. The first account you make is the admin.
2. On your phone install **Immich** (App Store / Play Store), and **Tailscale** if it isn't there yet.
3. In the Immich app, server URL: `http://homeserver:2283`, then log in.
4. Tap the cloud icon (top right), choose the albums to back up (e.g. **Recents**), and switch on **Enable Backup**.
   Also switch on **background backup** so it uploads without the app open.
5. Optional, faster at home: app **Settings → Networking → Automatic URL switching**. Home Wi-Fi `YOUR_WIFI` → `http://YOUR_SERVER_IP:2283`, otherwise `http://homeserver:2283`.

The first backup of a full camera roll can take hours. Leave the phone charging on Wi-Fi.

### Step 5: Nextcloud (cloud drive)
```bash
sudo bash 09-nextcloud.sh
```
When it says so, open http://homeserver:8081, choose an admin username and password, click **Install**.
Skip "recommended apps". Then go back to the terminal and press **Enter**. It finishes the setup.

Apps: https://nextcloud.com/install/#install-clients (Windows, iPhone, Android).
Server address in the apps: `http://homeserver:8081` (Tailscale on). If an app warns that the
connection isn't secure (http), that's expected: Tailscale encrypts the traffic anyway.

---

## Everyday commands (on the server, no sudo)

| Command | What it does |
|---|---|
| `bash ~/homelab-scripts/apps.sh` | Which apps are running (also menu **a**) |
| `bash ~/homelab-scripts/apps.sh update` | Update all apps (also menu **u**). Once a month is fine |
| `bash ~/homelab-scripts/apps.sh restart immich` | Restart one app (`pihole`, `immich`, `nextcloud`) |
| `bash ~/homelab-scripts/apps.sh stop immich` | Stop one app (`start` to start it again) |
| `bash ~/homelab-scripts/apps.sh logs nextcloud` | Last 50 log lines, when something's wrong |
| `docker ps` | All containers and how long they've been up |
| `pihole status` | Pi-hole commands work like before, but **without sudo** (see PIHOLE.md) |

Containers start by themselves after a reboot or power cut.

## Backups: important
Immich and Nextcloud keep your files on the server's **only drive**. If it dies, they're gone.
Keep your phone's own photos until you have a second copy, e.g. an external USB drive (ask Claude to set up a nightly copy).

## Old Pi-hole
The old Pi-hole is switched off but still installed, so the rollback works. After a week or so with
no problems it can be removed for good. Ask Claude to walk you through it then: the uninstaller
asks several questions, and the plain `pihole` command now goes to the container instead.
