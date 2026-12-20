# Simple menu for managing the homelab without typing commands.
# Start it by double-clicking Homelab.bat in the main folder.

. "$PSScriptRoot\config.ps1"

# Use the "homelab" shortcut if it's set up, otherwise user@ip.
$sshConfig = Join-Path $env:USERPROFILE ".ssh\config"
$Target = "$User@$ServerIP"
if ((Test-Path $sshConfig) -and (Select-String -Path $sshConfig -Pattern "^Host\s+$Alias\s*$" -Quiet)) { $Target = $Alias }

function Confirm-Action($msg) {
    (Read-Host "$msg (y/n)") -match '^[yY]'
}

$running = $true
while ($running) {
    Clear-Host
    Write-Host "=============================" -ForegroundColor Cyan
    Write-Host "        HOMELAB MENU"          -ForegroundColor Cyan
    Write-Host "   server: $Target ($ServerIP)"
    Write-Host "=============================" -ForegroundColor Cyan
    Write-Host " 1) Open a terminal on the server (SSH)"
    Write-Host " 2) Server status (disk, memory, services)"
    Write-Host " 3) Install updates"
    Write-Host " 4) Open CasaOS in browser"
    Write-Host " 5) Open Cockpit in browser"
    Write-Host " 6) Copy scripts to the server"
    Write-Host " 7) Set up SSH key (one time)"
    Write-Host " 8) Check connection"
    Write-Host " 9) Reboot server"
    Write-Host " 0) Shut down server"
    Write-Host " p) Power-cut report (run after an outage)"
    Write-Host " a) Docker apps: which are running"
    Write-Host " u) Docker apps: update all"
    Write-Host " i) Open Immich (photos)    n) Open Nextcloud (files)    h) Open Pi-hole"
    Write-Host " q) Quit"
    $c = Read-Host "Choose"
    switch ($c) {
        '1' { ssh $Target }
        '2' { ssh $Target 'bash ~/homelab-scripts/status.sh' }
        '3' { ssh -t $Target 'sudo bash ~/homelab-scripts/update.sh' }
        '4' { Start-Process "http://$ServerIP" }
        '5' { Start-Process "https://$($ServerIP):9090" }
        '6' { & "$PSScriptRoot\push-scripts.ps1" }
        '7' { & "$PSScriptRoot\setup-ssh-key.ps1" }
        '8' {
            $r = Test-NetConnection $ServerIP -Port 22 -WarningAction SilentlyContinue
            if ($r.TcpTestSucceeded) { Write-Host "Server is reachable." -ForegroundColor Green }
            else { Write-Host "Can't reach $ServerIP. Are you on home Wi-Fi (or Tailscale)?" -ForegroundColor Red }
        }
        '9' { if (Confirm-Action "Reboot the server?") { ssh -t $Target 'sudo reboot' } }
        '0' { if (Confirm-Action "Shut down the server? You'll need to press its power button to start it again.") { ssh -t $Target 'sudo shutdown now' } }
        'p' { ssh -t $Target 'sudo bash ~/homelab-scripts/outage-report.sh' }
        'a' { ssh $Target 'bash ~/homelab-scripts/apps.sh' }
        'u' { ssh -t $Target 'bash ~/homelab-scripts/apps.sh update' }
        'i' { Start-Process "http://$($ServerIP):2283" }
        'n' { Start-Process "http://$($ServerIP):8081" }
        'h' { Start-Process "http://$($ServerIP):8080/admin" }
        'q' { $running = $false; continue }
        default { Write-Host "Unknown choice." -ForegroundColor Yellow }
    }
    if ($running) { Read-Host "Press Enter to go back to the menu" | Out-Null }
}
