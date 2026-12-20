# One-time setup on your main laptop:
#  1. creates an SSH key (so you don't type your password every time)
#  2. copies it to the server (asks for your server password ONCE)
#  3. adds a shortcut so "ssh homelab" works
# Your main laptop must be able to reach the server (same home Wi-Fi, or Tailscale).

. "$PSScriptRoot\config.ps1"
$ErrorActionPreference = "Stop"

$sshDir = Join-Path $env:USERPROFILE ".ssh"
$key    = Join-Path $sshDir "id_ed25519"
$config = Join-Path $sshDir "config"

if (-not (Test-Path $sshDir)) { New-Item -ItemType Directory -Path $sshDir | Out-Null }

if (-not (Test-Path $key)) {
    Write-Host "Creating an SSH key. When asked for a passphrase, just press Enter twice." -ForegroundColor Cyan
    ssh-keygen -t ed25519 -f $key -C "$env:USERNAME@$env:COMPUTERNAME"
} else {
    Write-Host "SSH key already exists, reusing it." -ForegroundColor Green
}

Write-Host "Copying the key to $User@$ServerIP - type your SERVER password when asked." -ForegroundColor Cyan
$remote = 'mkdir -p ~/.ssh && chmod 700 ~/.ssh && k=$(cat) && touch ~/.ssh/authorized_keys && (grep -qxF "$k" ~/.ssh/authorized_keys || echo "$k" >> ~/.ssh/authorized_keys) && chmod 600 ~/.ssh/authorized_keys'
Get-Content "$key.pub" | ssh "$User@$ServerIP" $remote
if ($LASTEXITCODE -ne 0) { throw "Could not copy the key. Is the server reachable? Try: ping $ServerIP" }

# Write (or replace) the "homelab" shortcut in ~/.ssh/config, as plain ASCII.
$block = @(
    "Host $Alias",
    "    HostName $ServerIP",
    "    User $User",
    "    IdentityFile ~/.ssh/id_ed25519",
    "    ServerAliveInterval 30"
)
$lines = @()
if (Test-Path $config) { $lines = Get-Content $config }
$out = @(); $skip = $false
foreach ($l in $lines) {
    if ($l -match "^Host\s+$Alias\s*$") { $skip = $true; continue }
    if ($skip -and $l -match "^Host\s") { $skip = $false }
    if (-not $skip) { $out += $l }
}
$out += $block
Set-Content -Path $config -Value $out -Encoding ascii

Write-Host "Testing passwordless login..." -ForegroundColor Cyan
ssh -o BatchMode=yes $Alias 'echo Connected to: $(hostname)'
if ($LASTEXITCODE -eq 0) {
    Write-Host "All set. From now on just type:  ssh $Alias" -ForegroundColor Green
} else {
    Write-Host "Key copied, but the test failed. Try: ssh $Alias" -ForegroundColor Yellow
}
