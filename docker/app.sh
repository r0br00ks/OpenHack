#!/usr/bin/env bash
# The app container has no network. It is reached, and reaches the model, only
# through the two unix sockets it shares with the gateway container.
set -euo pipefail
# Coolify hands every variable to every service. Start again without the Bitwarden token, so it
# is not in the environment of any process here, this one included.
if [ -n "${BWS_ACCESS_TOKEN+set}" ]; then exec env -u BWS_ACCESS_TOKEN bash "$0"; fi
home="${OPENHACK_HOME:-/data}"
sockets="${SOCKET_DIR:-/run/openhack}"
here="$(dirname "$0")"

# First start only: later changes made in Settings are kept.
[ -e "$home/settings.json" ] || install -m 600 "$here/settings.json" "$home/settings.json"

rm -f "$sockets/app.sock"
SOCKET_DIR="$sockets" caddy run --config "$here/app.Caddyfile" --adapter caddyfile &
caddy_pid=$!
bun "${OPENHACK_CLI:-/app/dist/cli.js}" dashboard --no-open --port 6969 --home "$home" &
app_pid=$!

# SIGTERM makes OpenHack checkpoint running scans before it exits.
trap 'kill -TERM "$app_pid" 2>/dev/null; wait "$app_pid"; kill "$caddy_pid" 2>/dev/null; exit 0' TERM INT
status=0
wait -n "$caddy_pid" "$app_pid" || status=$?
echo "A process in the app container stopped (status $status)." >&2
kill "$app_pid" "$caddy_pid" 2>/dev/null || true
exit 1
