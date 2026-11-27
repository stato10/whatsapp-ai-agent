#!/usr/bin/env bash
# Sends a fake WhatsApp message to your server, as if a customer wrote it.
# The bot will try to answer that number through the real WhatsApp API,
# so use your own (verified) number as FROM.
#   bash scripts/test-webhook.sh https://bot.example.com 972501234567 "היי, יש תור פנוי מחר?"
set -euo pipefail
URL="${1:?base url, e.g. https://bot.example.com}"
FROM="${2:?sender number, e.g. 972501234567}"
TEXT="${3:-היי, מה שעות הפעילות?}"
ID="wamid.test.$(date +%s%N)"

python3 - "$FROM" "$TEXT" "$ID" > /tmp/wa-test.json <<'EOF'
import json, sys
f, t, i = sys.argv[1:]
print(json.dumps({"object": "whatsapp_business_account", "entry": [{"changes": [{"field": "messages", "value": {
  "contacts": [{"wa_id": f, "profile": {"name": "Test"}}],
  "messages": [{"from": f, "id": i, "type": "text", "text": {"body": t}}]}}]}]}, ensure_ascii=False))
EOF
curl -sS -X POST "$URL/webhook/whatsapp" -H 'Content-Type: application/json' --data @/tmp/wa-test.json
echo
