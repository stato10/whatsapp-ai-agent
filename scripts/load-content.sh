#!/usr/bin/env bash
# Loads prompts/system-prompt.md and knowledge/business.md into the database.
# Run after every edit to those files:  sudo bash scripts/load-content.sh
# The bot uses the new text from the next message on; no restart needed.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"   # relative paths below survive a project folder with spaces
PSQL=${PSQL:-"docker compose -f infra/docker-compose.yml --env-file infra/.env exec -T postgres psql -U bot -d bot -v ON_ERROR_STOP=1"}

load() {
  local key="$1" file="$2"
  # psql variables (:'v') quote the file content safely, whatever characters it contains
  echo "INSERT INTO settings (key, value) VALUES ('$key', :'v')
        ON CONFLICT (key) DO UPDATE SET value = EXCLUDED.value, updated_at = now();" \
    | $PSQL -q -v v="$(cat "$file")"
  echo "loaded $key ← $file"
}

load system_prompt "$ROOT/prompts/system-prompt.md"
load knowledge     "$ROOT/knowledge/business.md"
