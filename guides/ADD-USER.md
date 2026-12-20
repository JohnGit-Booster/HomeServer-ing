# Adding a new file-sharing user (example: User3)

This gives one person their **own password-protected folder** on the homelab (UL).
Filled in for **User3**. For someone else, change the name everywhere (see "Adding someone else" at the bottom).

| | Value |
|---|---|
| Login (username) | `user3` |
| Folder name | `User3 Files` |
| Folder on UL | `/DATA/User3 Files` |
| Who can open it | Only `user3` |

> Usernames: lowercase, **no spaces**. Folder names can have spaces.

---

## Which window?
- `PS C:\Users\YourName>` = **your laptop** (PowerShell)
- `youruser@homeserver:~$` = **UL** (after `ssh youruser@homeserver`)

Run **one command at a time**. Don't paste several at once.

---

## Step 1 - The folder (CasaOS website)
- If **User3 Files** doesn't exist yet: create it in the CasaOS **Files** app.
- If it's already **Shared** in CasaOS: right-click it -> **Share** -> turn it **OFF**.

CasaOS sharing has **no password** (anyone on the Wi-Fi gets in). We share it ourselves in Step 3 with a password.
Turning sharing off does **not** delete any files.

## Step 2 - Log in to UL (laptop PowerShell)
```
ssh youruser@homeserver
```

## Step 3 - Add the locked folder (UL)
Copy and paste this as **one line**:
```bash
printf '\n[User3 Files]\n   comment = User3 Files (password protected)\n   path = /DATA/User3 Files\n   browseable = yes\n   read only = no\n   guest ok = no\n   valid users = user3\n   create mask = 0777\n   directory mask = 0777\n   force user = root\n' | sudo tee -a /etc/samba/smb.homelab.conf
```
It prints the settings back. That's normal. **Only run it once.**

## Step 4 - Create User3's login (UL)
```bash
sudo useradd -M -s /usr/sbin/nologin user3
```
- `-M` = no home folder, `-s /usr/sbin/nologin` = she **can't log in to UL**, only open her files.
- If it says `user 'user3' already exists`, that's fine. Go to the next command.

```bash
sudo smbpasswd -a user3
```
Type **her** new password twice (nothing shows while typing). You should see `Added user user3.`

## Step 5 - Check and restart (UL)
```bash
sudo testparm -s 2>/dev/null | grep -A9 "User3 Files"
```
Should show `valid users = user3` and **no** `guest ok = Yes`.
If `guest ok = Yes` shows, Step 1 (turning off CasaOS sharing) didn't work.

```bash
sudo systemctl restart smbd
```

## Step 6 - User3 connects
**At home**
- Windows: Win + R -> `\\YOUR_SERVER_IP\User3 Files` -> user `user3` + her password -> tick *Remember my credentials*
- Mac: Finder -> Cmd + K -> `smb://YOUR_SERVER_IP/User3 Files` -> **Registered User** -> `user3` + her password
- iPhone: Files app -> **...** -> Connect to Server -> `smb://YOUR_SERVER_IP` -> **Registered User**
- Android: an SMB file manager (e.g. Solid Explorer) -> `smb://YOUR_SERVER_IP`

**From anywhere (optional, Tailscale)**
1. You: https://login.tailscale.com/admin/machines -> **homeserver** -> **...** -> **Share...** -> send her the link.
2. User3: installs Tailscale, signs in with **her own** account, accepts the link.
3. She connects to `YOUR_SERVER_TAILSCALE_IP` instead of `YOUR_SERVER_IP`.

She only gets access to UL, not your laptop or other devices.

---

## Handy extras (UL)
| To... | Run |
|---|---|
| Let you open her folder too | `sudo nano /etc/samba/smb.homelab.conf` -> change her line to `valid users = user3 youruser` -> Ctrl+O, Enter, Ctrl+X -> `sudo systemctl restart smbd` |
| Change her password | `sudo smbpasswd user3` |
| Remove her login | `sudo smbpasswd -x user3` then `sudo userdel user3` |
| List all file-sharing logins | `sudo pdbedit -L` |
| See all locked folders | `cat /etc/samba/smb.homelab.conf` |

## Troubleshooting
| Problem | Fix |
|---|---|
| "Access denied" with the right password | Check the name in `valid users` matches the login exactly. Restart: `sudo systemctl restart smbd` |
| Opens without asking for a password | It's still shared in CasaOS (Step 1), or that device saved the password (normal) |
| Windows: "multiple connections ... not allowed" | Laptop PowerShell: `net use \\YOUR_SERVER_IP\IPC$ /delete` then try again |
| `No such file or directory` for smb.homelab.conf | The locked-shares file isn't on UL. See SAMBA setup notes / ask Claude |

---

## Adding someone else
Pick a login (e.g. `mia`) and a folder (e.g. `Mia Files`), then repeat Steps 1-6, changing:
- `[User3 Files]`, `path = /DATA/User3 Files`, `valid users = user3` in Step 3
- `user3` in Steps 4 and 6
- `User3 Files` in Steps 5 and 6

## Current users (keep this list updated)
| Login | Folder | Notes |
|---|---|---|
| `youruser` | User1 Files | You. Same name as the UL login, separate password |
| `user2` | User2 Files | Brother |
| `user3` | User3 Files | Planned |
