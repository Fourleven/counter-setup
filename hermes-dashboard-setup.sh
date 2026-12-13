#!/bin/sh
# Counter pairing helper (Unix).
#
# Prints a hermes://pair v2 link and, when possible, a QR code. The link only
# carries the Dashboard URL and username; the password is entered in Counter
# and never written here.
set -eu

URL=""
USER_NAME=""
NEW_ACCESS=0
SHOW_HELP=0
for arg in "$@"; do
  case "$arg" in
    --url=*) URL="${arg#--url=}" ;;
    --user=*) USER_NAME="${arg#--user=}" ;;
    --new-access) NEW_ACCESS=1 ;;
    --url)
      echo "Use --url=http://host:port" >&2
      exit 2
      ;;
    --user)
      echo "Use --user=name" >&2
      exit 2
      ;;
    -h|--help) SHOW_HELP=1 ;;
    *)
      echo "Unknown option: $arg" >&2
      exit 2
      ;;
  esac
done

if [ "$SHOW_HELP" = 1 ]; then
  cat <<'EOF'
Counter pairing helper

  curl -fsSL .../hermes-dashboard-setup.sh | sh -s -- [options]

Options:
  --url=http://host:port   Dashboard base URL. Defaults to the Tailscale
                           IPv4 address when available, else the LAN address.
  --user=name              Dashboard username. Asked interactively when a
                           terminal is available, else the current login name.

Start the Dashboard first, for example:
  hermes dashboard --host 0.0.0.0
EOF
  exit 0
fi

if [ -z "$URL" ]; then
  HOST=""
  if command -v tailscale >/dev/null 2>&1; then
    HOST="$(tailscale ip -4 2>/dev/null | head -n 1 || true)"
  fi
  if [ -z "$HOST" ]; then
    HOST="$(hostname -I 2>/dev/null | awk '{print $1}' || true)"
  fi
  if [ -z "$HOST" ] && command -v ipconfig >/dev/null 2>&1; then
    HOST="$(ipconfig getifaddr en0 2>/dev/null || true)"
  fi
  if [ -z "$HOST" ]; then
    echo "Could not determine a host address. Pass --url=http://host:port." >&2
    exit 1
  fi
  URL="http://$HOST:9119"
fi

case "$URL" in
  http://*|https://*) ;;
  *)
    echo "URL must start with http:// or https://: $URL" >&2
    exit 2
    ;;
esac

if [ -z "$USER_NAME" ]; then
  if [ -r /dev/tty ] && [ -w /dev/tty ]; then
    printf 'Dashboard username [%s]: ' "$(whoami)" >/dev/tty
    IFS= read -r USER_NAME </dev/tty || true
  fi
  [ -n "$USER_NAME" ] || USER_NAME="$(whoami)"
fi

LINK="$(python3 - "$URL" "$USER_NAME" <<'PY'
import sys
import urllib.parse as u
url, user = sys.argv[1], sys.argv[2]
pairs = [("v", "2"), ("url", url), ("user", user)]
print("hermes://pair?" + u.urlencode(pairs, quote_via=u.quote, safe=""))
PY
)" || {
  echo "python3 is required to build the pairing link." >&2
  exit 1
}

echo
echo "Dashboard: $URL"
echo "Username:  $USER_NAME"
echo
echo "$LINK"
echo
echo "Scan this with Counter. Enter the Dashboard password in the app."
if [ "$NEW_ACCESS" = 1 ]; then
  echo "This helper only issues a pairing code; it does not rotate the Dashboard password."
  echo "To set a new password, use: hermes config unset dashboard.basic_auth.password_hash"
  echo "then stop and start the Dashboard."
fi
echo

if command -v qrencode >/dev/null 2>&1; then
  printf '%s' "$LINK" | qrencode -t ANSIUTF8 -l M && exit 0
fi

if python3 - <<'PY' 2>/dev/null
import qrcode  # noqa: F401
PY
then
  python3 - "$LINK" <<'PY'
import sys
import qrcode
qr = qrcode.QRCode(border=1)
qr.add_data(sys.argv[1])
qr.make()
qr.print_ascii(invert=True)
PY
  exit 0
fi

echo "No QR renderer found (install qrencode or Python qrcode)." >&2
echo "Paste the link above into Counter instead." >&2
