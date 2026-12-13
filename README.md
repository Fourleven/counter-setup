# Counter setup

Small helper that prints a `hermes://pair` QR code for an existing Hermes
Dashboard. Counter scans it to fill in the Dashboard address and username;
the password is entered in the app and is never put in the QR.

This does not install Hermes and does not change the Dashboard service. Start
the Dashboard first (for example `hermes dashboard --host 0.0.0.0`) and make
sure the phone can reach the chosen address.

## Unix

```sh
curl -fsSL https://raw.githubusercontent.com/Fourleven/counter-setup/setup-v1.0.0/hermes-dashboard-setup.sh | sh
```

Useful options (pass them after `sh -s --`):

```sh
... | sh -s -- --url http://100.94.224.27:9119 --user ilprimo
```

If no URL is given, the script prefers the Tailscale IPv4 address (`100.x`),
then the first LAN address. If no user is given, it asks on the terminal and
falls back to the current login name. QR rendering uses `qrencode`, then
Python `qrcode`; if neither is available the link is printed for manual
paste.

## Windows PowerShell

```powershell
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/Fourleven/counter-setup/setup-v1.0.0/hermes-dashboard-setup.ps1)))
```

Options: `-Url http://100.94.224.27:9119 -User ilprimo`.
