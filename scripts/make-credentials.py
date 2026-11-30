#!/usr/bin/env python3
"""Builds the n8n credentials import file from infra/.env.
n8n encrypts the values on import, and install.sh deletes this file right after."""
import json, sys

env_path, out_path = sys.argv[1], sys.argv[2]
env = {}
for line in open(env_path, encoding="utf-8"):
    line = line.strip()
    if line and not line.startswith("#") and "=" in line:
        k, v = line.split("=", 1)
        env[k.strip()] = v.strip().strip('"').strip("'")

creds = [
    {"id": "waHeaderAuth0001", "name": "WhatsApp Cloud API", "type": "httpHeaderAuth",
     "data": {"name": "Authorization", "value": "Bearer " + env.get("WA_ACCESS_TOKEN", "")}},
    {"id": "openAiApiCred001", "name": "OpenAI", "type": "openAiApi",
     "data": {"apiKey": env.get("OPENAI_API_KEY", ""),
              # Any OpenAI-compatible provider works (e.g. Groq's free tier)
              "url": env.get("OPENAI_BASE_URL") or "https://api.openai.com/v1"}},
    {"id": "postgresBotCred1", "name": "Bot Postgres", "type": "postgres",
     "data": {"host": env.get("PG_HOST", "postgres"), "port": int(env.get("PG_PORT", "5432")),
              "database": "bot", "user": "bot", "password": env.get("POSTGRES_PASSWORD", ""),
              "ssl": "disable"}},
]
with open(out_path, "w", encoding="utf-8") as f:
    json.dump(creds, f, indent=2)
print(f"credentials written: {len(creds)}")
