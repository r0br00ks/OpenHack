#!/usr/bin/env bash
# Reads the secrets from Bitwarden, then becomes Caddy. Only this container holds them.
set -euo pipefail
export SOCKET_DIR="${SOCKET_DIR:-/run/openhack}"
: "${BWS_ACCESS_TOKEN:?BWS_ACCESS_TOKEN is not set}"
: "${DASHBOARD_PASSWORD_SECRET_ID:?DASHBOARD_PASSWORD_SECRET_ID is not set}"
: "${MINIMAX_SECRET_ID:?MINIMAX_SECRET_ID is not set}"
: "${OLLAMA_SECRET_ID:?OLLAMA_SECRET_ID is not set}"

secret() {
  bws secret get "$1" --output json | bun -e 'const v = JSON.parse(await Bun.stdin.text()).value; if (!v) process.exit(1); process.stdout.write(v)'
}
password="$(secret "$DASHBOARD_PASSWORD_SECRET_ID")"
MINIMAX_API_KEY="$(secret "$MINIMAX_SECRET_ID")"
OLLAMA_API_KEY="$(secret "$OLLAMA_SECRET_ID")"
DASHBOARD_PASSWORD_HASH="$(printf '%s\n' "$password" | caddy hash-password)"
export MINIMAX_API_KEY OLLAMA_API_KEY DASHBOARD_PASSWORD_HASH
unset password BWS_ACCESS_TOKEN

rm -f "$SOCKET_DIR/llm.sock" "$SOCKET_DIR/ollama.sock"
exec caddy run --config "$(dirname "$0")/gateway.Caddyfile" --adapter caddyfile
