# Privacy and security

## Trust boundaries

| Boundary | What crosses | Control enforced |
| --- | --- | --- |
| Visitor browser to Cloudflare edge | Question via HTTPS POST body (never URL query string) | Zero cookies, zero analytics, zero JavaScript (`script-src 'none'`), `Referrer-Policy: no-referrer` |
| Cloudflare Worker to Gemini Decision 2 | Scrubbed text only (`PiiScrubber`, 400-char pre-cap, up to 520-char scrubbed output) | Emails, phones, SSNs, PO Boxes, street and Utah grid addresses, numeric/ISO/written dates, court docket IDs, capitalized self-introduced names after `"my name is"`, and long numeric IDs replaced while keeping common legal words (`circuit court`) and form IDs (`DS-5504`, `SS-5`); Paid API tier only (Google may keep submitted prompts up to 55 days for abuse monitoring, and authorized reviewers may read flagged text) |
| Cloudflare Worker to Cloudflare D1 | Per-request `reqId`-scoped reads/writes for UTC month/day keys and integer micro-dollars | `spend_periods` table has no column for question text, IP, or session ID; D1 read errors fail closed to fallback |
| Tiebreaker follow-up (`POST /resolve`) | Base64url `vec` token containing quantized `[0, 1]` probabilities and enum codes | Contains zero visitor text; avoids calling Gemini a second time; `GET /ask` and `GET /resolve` render the calm front door rather than storing answers in URLs |
| Public pages to third-party origins | None on load | All fonts and CSS are self-hosted; `Leave this site fast` navigates directly out to `weather.gov` (with caveat that browser history remains) |

## Security headers (`edge/_headers` and Worker responses)

- `Content-Security-Policy: default-src 'none'; script-src 'none'; style-src 'self'; img-src 'self'; font-src 'self'; manifest-src 'self'; base-uri 'none'; form-action 'self'; frame-ancestors 'none'; object-src 'none'; upgrade-insecure-requests`
- `Strict-Transport-Security: max-age=31536000; includeSubDomains`
- `X-Content-Type-Options: nosniff`
- `X-Frame-Options: DENY`
- `Referrer-Policy: no-referrer`
- `Permissions-Policy` disabling camera, microphone, geolocation, payment, USB, and motion sensors.
- `X-Robots-Tag: noindex, nofollow` applied on `preview.civicdesk.net`.
- `edge/test/worker_runtime_test.mjs` asserts that Worker `200`, `429`, and `500` responses match every header in `edge/_headers`, and runs the Worker's real D1 SQL statements against SQLite initialized from `edge/migrations/0001_spend_ledger.sql`.

## Runtime guards, rate limits, and telemetry defaults

- `edge/wrangler.jsonc` sets `"observability": { "enabled": false, "logs": { "enabled": false }, "traces": { "enabled": false } }` so Worker logs, spans, query strings, and D1 SQL query text are disabled.
- `ASK_RATE_LIMITER` enforces 10 submissions per 60 seconds per client IP on both `POST /ask` and `POST /resolve` (`429 Retry-After: 60`), keeping static directory and safety pages unaffected. Because `ASK_RATE_LIMITER` runs inside the Worker (and `/healthz` performs two unthrottled D1 reads per call), requests it rejects still count toward the 100,000/day Workers Free allowance; owners should also enable Cloudflare's Free-plan WAF rate-limiting rule in front of `/ask`, `/resolve`, and `/healthz` (see `docs/setup/accounts.md`). Cloudflare transiently processes client IP addresses at the network edge for DDoS protection and rate limiting without writing them to D1. On `civicdesk.net` and `preview.civicdesk.net`, if `ASK_RATE_LIMITER` is missing without an explicit test flag, the Worker fails closed into offline matching (`PlainDartMatcher`) rather than exposing unthrottled paid API calls.
- Live Gemini Decision 2 responses always run alongside `PlainDartMatcher` as a deterministic safety backstop (`DecisionVector.withSafetyBackstop`), taking the maximum danger, self-harm, and protective-order scores. Non-blocked API replies missing or invalidating `immediate_danger` fail closed into the offline matcher.
- `POST /ask` and `POST /resolve` stream request bodies with a hard 4,096-byte cap before UTF-8 decoding (`413`), return HTTP `400` with calm UI notices on malformed percent-encoding or missing `step=tiebreak` selections, and wrap the fetch handler in a top-level error boundary that preserves security headers with zero JS even on `500`.
- `WorkerFetchHttpClient` enforces an 8-second `AbortController` timeout on Gemini requests, never leaks `GEMINI_API_KEY`, records the pre-flight estimated micro-dollar cost when a failure leaves the billing outcome unknown (timeout, network error, 5xx, or partial reply), and falls back to `PlainDartMatcher` (`$0.00`).
- `/healthz` returns `{"ok": true, "mode": "..."}` without exposing D1 spend totals.
- `SpendGuard` fails closed to `PlainDartMatcher` at `$0.25/day` or `$3.00/month`.
