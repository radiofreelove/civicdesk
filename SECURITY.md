# Security Policy

## Scope and reporting

CivicDesk does not store visitor questions, set cookies, run client-side JavaScript, record IP addresses in D1, or enable Workers request tracing (`traces.enabled: false`). When `POST /ask` calls Google Gemini Decision 2 over HTTPS on the Paid API tier, only scrubbed, 400-character-capped text is sent (and Google may log brief API abuse checks under Google API terms). Static pages in `/directory/` and `/safety/` make zero API calls.

If you find a security issue, a way to bypass PII scrubbing, a cross-site scripting vector, or a broken safety gate:

1. Do not open a public GitHub issue with exploit details.
2. Email `editor@civicdesk.net` or open a private GitHub Security Advisory on `radiofreelove/civicdesk`.

## Verification

You can audit our security controls directly:

- `edge/_headers` and `edge/tool/build_worker.dart` enforce `script-src 'none'`, `frame-ancestors 'none'`, and `Referrer-Policy: no-referrer`.
- `packages/civicdesk_decide/lib/src/pii_scrubber.dart` runs before any Gemini API request, stripping emails, phones, SSNs, addresses, Utah grid coordinates, dates, and case numbers.
- `edge/tool/build_worker.dart` enforces streaming 4,096-byte POST limits, an 8-second Gemini `AbortController` timeout, per-request D1 bindings, and `ASK_RATE_LIMITER` (`429 Retry-After: 60`).
- `edge/migrations/0001_spend_ledger.sql` shows the complete database schema (aggregate daily and monthly integer counters only).
