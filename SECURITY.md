# Security Policy

## Scope and reporting

CivicDesk stores no visitor questions, cookies, IP logs, or analytics. The only visitor data that crosses a boundary is the scrubbed, 400-character-capped question sent to Google Gemini Decision 2 over HTTPS.

If you find a security issue, a way to bypass PII scrubbing, a cross-site scripting vector, or a broken safety gate:

1. Do not open a public GitHub issue with exploit details.
2. Email `editor@civicdesk.net` or open a private GitHub Security Advisory on `radiofreelove/civicdesk`.

## Verification

You can audit our security controls directly:

- `edge/_headers` enforces `script-src 'none'`, `frame-ancestors 'none'`, and `Referrer-Policy: no-referrer`.
- `packages/civicdesk_decide/lib/src/pii_scrubber.dart` runs before any Gemini API request.
- `edge/migrations/0001_spend_ledger.sql` shows the complete database schema (aggregate daily and monthly integer counters only).
