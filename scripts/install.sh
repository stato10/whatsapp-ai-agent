#!/usr/bin/env bash
# One-shot installer for a fresh Ubuntu server.
#   git clone <repo> && cd whatsapp-ai-agent
#   cp infra/.env.example infra/.env && nano infra/.env     # fill in your keys
#   sudo bash scripts/install.sh
#
# Free local mode (your own computer with Docker, no server or domain needed):
#   bash scripts/install.sh --local
#
# Safe to run again (e.g. after changing keys or pulling new workflows).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
# Work from the project root with relative paths, so a folder name with spaces
# (e.g. "GitHub Project") doesn't break the unquoted $COMPOSE command strings.
cd "$ROOT"
ENV="$ROOT/infra/.env"
LOCAL=false
[ "${1:-}" = "--local" ] && LOCAL=true

if $LOCAL; then
  COMPOSE="docker compose -f infra/docker-compose.yml -f infra/docker-compose.local.yml --env-file infra/.env"
  command -v docker >/dev/null || { echo "Install Docker Desktop first: https://www.docker.com/products/docker-desktop/"; exit 1; }
  docker info >/dev/null 2>&1 || { echo "Docker is not running. Start Docker Desktop and try again."; exit 1; }
else
  COMPOSE="docker compose -f infra/docker-compose.yml --env-file infra/.env"
  [ "$(id -u)" -eq 0 ] || { echo "Run with sudo: sudo bash scripts/install.sh"; exit 1; }
fi
export PSQL="$COMPOSE exec -T postgres psql -U bot -d bot -v ON_ERROR_STOP=1"

if [ ! -f "$ENV" ]; then
  cp "$ROOT/infra/.env.example" "$ENV"
  echo "Created infra/.env — fill in your values (nano infra/.env) and run this script again."
  exit 1
fi

get() { grep -E "^$1=" "$ENV" | head -n1 | cut -d= -f2- | tr -d '\r'; }
# Portable in-place edit (GNU and macOS sed differ on -i)
setv() {
  if grep -qE "^$1=" "$ENV"; then
    sed "s|^$1=.*|$1=$2|" "$ENV" > "$ENV.tmp" && cat "$ENV.tmp" > "$ENV" && rm -f "$ENV.tmp"
  else
    echo "$1=$2" >> "$ENV"
  fi
}

required="WA_ACCESS_TOKEN WA_PHONE_NUMBER_ID WA_VERIFY_TOKEN OWNER_PHONE OPENAI_API_KEY"
$LOCAL || required="DOMAIN EMAIL $required"
missing=()
for k in $required; do
  v="$(get $k)"
  if [ -z "$v" ] || [[ "$v" == *example.com* ]] || [ "$v" = "change-me-to-a-random-string" ]; then missing+=("$k"); fi
done
if [ ${#missing[@]} -gt 0 ]; then
  echo "Missing values in infra/.env: ${missing[*]}"; exit 1
fi

# Generate secrets once
[ -n "$(get N8N_ENCRYPTION_KEY)" ] || setv N8N_ENCRYPTION_KEY "$(openssl rand -hex 32)"
[ -n "$(get POSTGRES_PASSWORD)" ] || setv POSTGRES_PASSWORD "$(openssl rand -hex 16)"
chmod 600 "$ENV"

if ! $LOCAL; then
  echo ">> Installing Docker + firewall"
  apt-get update -y -qq
  apt-get install -y -qq curl ufw python3 openssl >/dev/null
  command -v docker >/dev/null || curl -fsSL https://get.docker.com | sh
  ufw allow OpenSSH >/dev/null; ufw allow 80/tcp >/dev/null; ufw allow 443/tcp >/dev/null; ufw --force enable >/dev/null
fi

echo ">> Starting services"
$COMPOSE up -d
echo -n ">> Waiting for n8n"
up=false
# /healthz answers before the first-run DB migrations finish; /healthz/readiness waits for them.
# Importing while they run makes the CLI start its own migrations in parallel and crash.
for i in $(seq 1 100); do curl -sf http://127.0.0.1:5678/healthz/readiness >/dev/null && { up=true; break; }; echo -n .; sleep 3; done; echo
$up || { echo "n8n did not start. See: $COMPOSE logs n8n"; exit 1; }

echo ">> Loading system prompt + business knowledge"
bash "$ROOT/scripts/load-content.sh"

echo ">> Importing credentials and workflows"
IMPORT="$ROOT/infra/import"
mkdir -p "$IMPORT/workflows"
cp "$ROOT"/workflows/*.json "$IMPORT/workflows/"
python3 "$ROOT/scripts/make-credentials.py" "$ENV" "$IMPORT/credentials.json"
chmod 644 "$IMPORT/credentials.json"   # the n8n container user must read it; deleted right after
trap 'rm -f "$IMPORT/credentials.json"' EXIT
$COMPOSE exec -T n8n n8n import:credentials --input=/import/credentials.json
rm -f "$IMPORT/credentials.json"
$COMPOSE exec -T n8n n8n import:workflow --separate --input=/import/workflows
for id in waAgentMainFlow1 waSchedulerFlow1; do
  $COMPOSE exec -T n8n n8n publish:workflow --id=$id
done
$COMPOSE restart n8n >/dev/null

if $LOCAL; then
  PUBLIC="$(bash "$ROOT/scripts/tunnel-url.sh" || echo "<tunnel not up yet — run: bash scripts/tunnel-url.sh>")"
  cat <<EOF

✅ Installed (local mode).

1. Open http://localhost:5678 and create your n8n owner account.
2. In Meta (developers.facebook.com → your app → WhatsApp → Configuration → Webhook):
     Callback URL : $PUBLIC/webhook/whatsapp
     Verify token : $(get WA_VERIFY_TOKEN)
   Then subscribe to the "messages" field.
3. Send a WhatsApp message to your business number. 🎉

The bot answers only while this computer and Docker are running.
The tunnel address changes when the tunnel restarts (e.g. after a reboot):
run  bash scripts/tunnel-url.sh  and paste the new Callback URL into Meta.

EOF
  exit 0
fi

DOMAIN="$(get DOMAIN)"
cat <<EOF

✅ Installed.

1. Open https://$DOMAIN and create your n8n owner account.
2. In Meta (developers.facebook.com → your app → WhatsApp → Configuration → Webhook):
     Callback URL : https://$DOMAIN/webhook/whatsapp
     Verify token : $(get WA_VERIFY_TOKEN)
   Then subscribe to the "messages" field.
3. Send a WhatsApp message to your business number. 🎉

EOF
