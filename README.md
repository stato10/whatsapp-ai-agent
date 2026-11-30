# WhatsApp AI Agent for Small Businesses

An AI receptionist on WhatsApp: answers customer questions from the business's own knowledge base, books appointments, understands voice notes, follows up with leads, sends reminders, and hands the conversation to a human when needed.

Built with **n8n**, **WhatsApp Cloud API**, **OpenAI** and **PostgreSQL**, deployed with Docker on a single VPS behind automatic HTTPS. Ships with a demo knowledge base for a (fictional) physiotherapy clinic.

> 🇮🇱 Setup guide (Hebrew): [docs/SETUP.md](docs/SETUP.md)

## Features

| | |
|---|---|
| 💬 **Grounded answers** | Replies only from `knowledge/business.md`; never invents prices or hours |
| 🎙️ **Voice notes** | Transcribed (Whisper) and answered like text |
| 📅 **Booking** | Checks real availability, books, lists and cancels appointments; DB-level guarantee against double booking |
| 🗂️ **Mini CRM** | Every contact, status (`new → qualified → booked / handoff`) and full message log in Postgres |
| 🔁 **Follow-ups** | Nudges leads who went quiet (twice, inside WhatsApp's 24h window, business hours only) |
| ⏰ **Reminders** | ~24h before the appointment; uses an approved template outside the 24h window |
| 🙋 **Human handoff** | Owner gets a WhatsApp alert with a `wa.me` link; the bot stays silent with that customer for 24h |
| 🔔 **Owner alerts** | New bookings and cancellations are pushed to the owner's WhatsApp |
| 🛡️ **Production details** | Webhook verification, duplicate-delivery dedupe, read receipts, persistent chat memory, secrets generated on install |

## Architecture

```mermaid
flowchart LR
  C[Customer on WhatsApp] -->|webhook| CA[Caddy HTTPS] --> N
  subgraph N[n8n]
    W1[Main agent workflow] --> A[AI Agent + 6 SQL tools]
    W2[Scheduler every 5 min]
  end
  A <--> O[OpenAI]
  A <--> P[(Postgres: contacts, messages, appointments, memory)]
  W2 <--> P
  N -->|Graph API| C
  W2 -->|alerts| OW[Business owner]
```

**Main workflow** – verify webhook → parse → save + dedupe → skip if a human took over → (voice → download → transcribe) → AI agent with memory and tools → send reply → log.

**Agent tools** (all plain SQL, so they're fast, cheap and auditable): `check_availability`, `book_appointment`, `get_my_appointments`, `cancel_appointment`, `save_lead_details`, `request_human`.

**Scheduler** – owner alerts, follow-ups, reminders. Every job "claims" rows with an atomic `UPDATE … RETURNING`, so nothing is sent twice.

## Repository layout

```
infra/       docker-compose (n8n, Postgres, Caddy; local override with a tunnel), DB schema, .env template
workflows/   n8n workflows (imported automatically)
knowledge/   business info the bot answers from  ← edit per client
prompts/     agent system prompt                 ← edit per client
scripts/     install.sh (--local), load-content.sh, test-webhook.sh, tunnel-url.sh
docs/        setup guide
```

## Quick start

```bash
git clone https://github.com/stato10/whatsapp-ai-agent.git && cd whatsapp-ai-agent
cp infra/.env.example infra/.env && nano infra/.env   # domain, Meta + OpenAI keys
sudo bash scripts/install.sh
```
Then point Meta's webhook to `https://<domain>/webhook/whatsapp`. Full walkthrough in [docs/SETUP.md](docs/SETUP.md).

### Zero-cost mode

Run it on your own machine with Docker Desktop, no server or domain needed:

```bash
bash scripts/install.sh --local
```

A Cloudflare quick tunnel gives n8n a public HTTPS URL for Meta's webhook (`scripts/tunnel-url.sh` prints it). Any OpenAI-compatible provider works through `OPENAI_BASE_URL`, e.g. Groq's free tier (Llama for chat, Whisper for voice notes). Together with Meta's free test number, the whole stack runs at no cost.

## Adapting to a new client

Edit `knowledge/business.md` (and optionally `prompts/system-prompt.md`), then run `sudo bash scripts/load-content.sh`. No workflow changes or restarts needed. Opening hours / slot length live in the two booking tools' SQL.

## Testing

The workflows were run end-to-end on n8n 2.49 + Postgres 16 against mock WhatsApp and OpenAI endpoints: webhook verification (valid/invalid token), status-only payloads, duplicate delivery, text and voice messages, availability → booking → double-booking rejection, human handoff + bot silence, owner alerts, follow-up and reminder jobs.

`scripts/test-webhook.sh` sends a fake customer message to your own server so you can test without a phone.

## License

MIT
