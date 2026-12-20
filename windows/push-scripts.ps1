# Copies the server scripts from this folder to the server (~/homelab-scripts).
# Needs setup-ssh-key.ps1 to have been run first.

. "$PSScriptRoot\config.ps1"
$src   = Join-Path $PSScriptRoot "..\server"
$files = (Get-ChildItem -Path $src -Filter *.sh).FullName

ssh $Alias "mkdir -p ~/homelab-scripts"
scp @files "$($Alias):~/homelab-scripts/"
ssh $Alias "chmod +x ~/homelab-scripts/*.sh && ls -l ~/homelab-scripts"
Write-Host "Scripts copied to ~/homelab-scripts on the server." -ForegroundColor Green
