-- CivicDesk spend ledger schema for Cloudflare D1 (Free tier).
-- Stores ONLY aggregate UTC daily and monthly micro-dollar totals and call counts.
-- Never stores visitor questions, IPs, session IDs, or cookies.

CREATE TABLE IF NOT EXISTS spend_periods (
  period_key TEXT PRIMARY KEY,
  spent_micros INTEGER NOT NULL DEFAULT 0,
  call_count INTEGER NOT NULL DEFAULT 0,
  fallback_count INTEGER NOT NULL DEFAULT 0,
  updated_at TEXT NOT NULL
);
