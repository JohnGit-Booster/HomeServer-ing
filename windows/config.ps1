# Shared settings for the Windows homelab scripts.
# After Tailscale is set up, change ServerIP to the server's Tailscale address
# (starts with 100.) so everything works away from home too, then run
# setup-ssh-key.ps1 again to update the "homelab" shortcut.
$ServerIP = "YOUR_SERVER_TAILSCALE_IP"   # Tailscale address (homeserver) - works at home and away
$User     = "youruser"
$Alias    = "homelab"
