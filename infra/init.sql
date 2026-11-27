-- WhatsApp AI Agent — database schema
SET TIME ZONE 'Asia/Jerusalem';

-- Free-text settings loaded from files (system prompt, knowledge base)
CREATE TABLE IF NOT EXISTS settings (
  key   TEXT PRIMARY KEY,
  value TEXT NOT NULL,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- One row per customer (WhatsApp number)
CREATE TABLE IF NOT EXISTS contacts (
  phone            TEXT PRIMARY KEY,
  name             TEXT,
  status           TEXT NOT NULL DEFAULT 'new',   -- new | qualified | booked | handoff
  interest         TEXT,
  takeover_at      TIMESTAMPTZ,                   -- set when a human took over (bot is silent for 24h)
  followups_sent   INT  NOT NULL DEFAULT 0,
  last_inbound_at  TIMESTAMPTZ,
  last_outbound_at TIMESTAMPTZ,
  created_at       TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Full message log (the CRM conversation history)
CREATE TABLE IF NOT EXISTS messages (
  id            BIGSERIAL PRIMARY KEY,
  phone         TEXT NOT NULL,
  direction     TEXT NOT NULL,                    -- in | out
  content       TEXT,
  wa_message_id TEXT UNIQUE,                      -- dedupe: Meta may deliver the same webhook twice
  created_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS messages_phone_idx ON messages (phone, created_at);

CREATE TABLE IF NOT EXISTS appointments (
  id            BIGSERIAL PRIMARY KEY,
  phone         TEXT NOT NULL,
  name          TEXT,
  service       TEXT,
  starts_at     TIMESTAMPTZ NOT NULL,
  status        TEXT NOT NULL DEFAULT 'booked',   -- booked | cancelled
  reminder_sent BOOLEAN NOT NULL DEFAULT false,
  created_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);
-- No double booking, even if two customers grab the same slot at once
CREATE UNIQUE INDEX IF NOT EXISTS appointments_slot_uniq ON appointments (starts_at) WHERE status = 'booked';

-- Messages to the business owner (new booking, human requested), sent by the scheduler
CREATE TABLE IF NOT EXISTS notifications (
  id         BIGSERIAL PRIMARY KEY,
  kind       TEXT NOT NULL,                       -- booking | cancel | handoff
  phone      TEXT NOT NULL,
  body       TEXT NOT NULL,
  sent       BOOLEAN NOT NULL DEFAULT false,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
