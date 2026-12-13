# Counter pairing helper (Windows PowerShell).
# Prints a hermes://pair v2 link and, when Python qrcode is available, a QR.
# The password is entered in Counter and is never written here.
param(
    [string]$Url = "",
    [string]$User = "",
    [switch]$NewAccess
)

$ErrorActionPreference = "Stop"

if (-not $Url) {
    $hostAddress = ""
    if (Get-Command tailscale -ErrorAction SilentlyContinue) {
        $hostAddress = (& tailscale ip -4 2>$null | Select-Object -First 1)
    }
    if (-not $hostAddress) {
        $hostAddress = (Get-NetIPAddress -AddressFamily IPv4 |
            Where-Object { $_.IPAddress -notlike "127.*" -and $_.PrefixOrigin -ne "WellKnown" } |
            Select-Object -First 1 -ExpandProperty IPAddress)
    }
    if (-not $hostAddress) {
        throw "Could not determine a host address. Pass -Url http://host:port."
    }
    $Url = "http://${hostAddress}:9119"
}

if ($Url -notmatch '^https?://') {
    throw "URL must start with http:// or https://: $Url"
}

if (-not $User) {
    $defaultUser = [Environment]::UserName
    $answer = Read-Host "Dashboard username [$defaultUser]"
    if ($answer) { $User = $answer } else { $User = $defaultUser }
}

$encodedUrl = [Uri]::EscapeDataString($Url)
$encodedUser = [Uri]::EscapeDataString($User)
$link = "hermes://pair?v=2&url=${encodedUrl}&user=${encodedUser}"

Write-Host ""
Write-Host "Dashboard: $Url"
Write-Host "Username:  $User"
Write-Host ""
Write-Host $link
Write-Host ""
Write-Host "Scan this with Counter. Enter the Dashboard password in the app."
if ($NewAccess) {
    Write-Host "This helper only issues a pairing code; it does not rotate the Dashboard password."
    Write-Host "To set a new password, use: hermes config unset dashboard.basic_auth.password_hash"
    Write-Host "then stop and start the Dashboard."
}
Write-Host ""

$python = Get-Command python -ErrorAction SilentlyContinue
if ($python) {
    $ok = & $python.Source -c "import qrcode" 2>$null
    if ($LASTEXITCODE -eq 0) {
        & $python.Source -c @"
import sys
import qrcode
qr = qrcode.QRCode(border=1)
qr.add_data(sys.argv[1])
qr.make()
qr.print_ascii(invert=True)
"@ $link
        exit 0
    }
}

Write-Host "No QR renderer found (install Python qrcode). Paste the link above instead."
