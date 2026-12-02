#!/usr/bin/env bash
# Local mode only: prints the current public address of the Cloudflare tunnel.
# It changes when the tunnel restarts (e.g. after a reboot); paste the new
# webhook URL into Meta when it does.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"   # relative paths below survive a project folder with spaces
COMPOSE="docker compose -f infra/docker-compose.yml -f infra/docker-compose.local.yml --env-file infra/.env"
for i in $(seq 1 30); do
  url="$($COMPOSE logs cloudflared 2>&1 | grep -oE 'https://[a-z0-9-]+\.trycloudflare\.com' | grep -v '//api\.' | tail -n1 || true)"
  [ -n "$url" ] && { echo "$url"; exit 0; }
  sleep 2
done
echo "Tunnel address not found. Check: $COMPOSE logs cloudflared" >&2
exit 1
