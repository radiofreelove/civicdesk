# Privacy and Threat Model

People looking up name changes, divorce records, fee waivers, crisis support, or protective orders often share machines, worry about search history, or cannot risk trackers building an inference profile around their legal situation.

CivicDesk is architected to leave minimal footprint by default rather than asking users to trust a privacy policy, and explains remaining limits clearly on `/privacy/`.

## Data flow and storage inventory

| Surface | Stored on disk or DB? | Logs / retention | Mechanism |
| --- | --- | --- | --- |
| Home page, cards, directory, safety, privacy | Static files only | No cookies, no session IDs, no JS analytics | Workers Static Assets + CSP `script-src 'none'` |
| Visitor question (`POST /ask`) | Not written to D1 or files | Ephemeral Worker memory only; scrubbed before Gemini; Google may keep prompts up to 55 days for abuse checks | Streaming 4 KB cap + `PiiScrubber` + Paid API tier |
| Tiebreaker follow-up (`POST /resolve`) | Not stored | Stateless base64url `vec` carries numeric probabilities only | [decision_vector.dart](../packages/civicdesk_decide/lib/src/decision_vector.dart) |
| Cost ledger (`civicdesk-ledger`) | Yes (Cloudflare D1) | Only `month:YYYY-MM` and `day:YYYY-MM-DD` integer micro-dollars | [0001_spend_ledger.sql](../edge/migrations/0001_spend_ledger.sql) |
| Edge Worker observability | Disabled | `"observability": { "enabled": false, "logs": { "enabled": false }, "traces": { "enabled": false } }` | [wrangler.jsonc](../edge/wrangler.jsonc) |

## What `PiiScrubber` removes before Gemini sees input

Implemented in [pii_scrubber.dart](../packages/civicdesk_decide/lib/src/pii_scrubber.dart):

- Pre-caps whitespace-normalized input at 400 characters and allows scrubbed placeholders to expand up to 520 characters so trailing context is preserved.
- Replaces email addresses (`[email removed]`), phone numbers (`[phone removed]`), SSNs (`[id removed]`), PO Boxes, ordinal/named street addresses, and Utah grid coordinates (`[address removed]`), numeric/ISO/written/month-day calendar dates (`[date removed]`), capitalized self-introduced names after `"my name is"` (`my name is [name removed]`), and multi-segment court docket IDs or remaining 5+ digit numbers (`[case number removed]` / `[number removed]`) while preserving legal terms (`circuit court`), `"1 way street"`, and form IDs (`DS-5504`, `SS-5`). Other names are not stripped automatically, so `/privacy/` and the form prompt ask visitors to leave them out.
- Ensures only Paid-tier Gemini (`gemini-decision-2` in an API-billing GCP project, 8-second timeout) receives the scrubbed string, keeping paid API terms (no training on customer content) while disclosing that Google may keep requests up to 55 days for abuse monitoring and authorized reviewers may read flagged text.

## HTTP security headers and edge limits

Enforced both on static responses ([edge/_headers](../edge/_headers)) and dynamic Worker HTML responses (including the top-level 500 error boundary), with header parity verified automatically in [worker_runtime_test.mjs](../edge/test/worker_runtime_test.mjs):

- `Content-Security-Policy: default-src 'none'; script-src 'none'; style-src 'self'; img-src 'self'; font-src 'self'; manifest-src 'self'; base-uri 'none'; form-action 'self'; frame-ancestors 'none'; object-src 'none'; upgrade-insecure-requests`
- `Referrer-Policy: no-referrer` (clicking an official `.gov` portal or `Leave this site fast` sends no `Referer` header)
- `X-Frame-Options: DENY`
- `X-Content-Type-Options: nosniff`
- `Strict-Transport-Security: max-age=31536000; includeSubDomains`
- `Permissions-Policy` disabling camera, microphone, geolocation, payment, USB, and motion sensors.
- `X-Robots-Tag: noindex, nofollow` on `preview.civicdesk.net` so staging stays out of search indexes.
- `ASK_RATE_LIMITER` enforces 10 `POST /ask` and `POST /resolve` calls per 60 seconds per IP (`429 Retry-After: 60`), fails closed to offline matching on production/preview hosts if missing, and Cloudflare transiently processes client IPs at the edge for DDoS and rate limiting without writing them to D1; `/healthz` omits all D1 spend figures. Pair this with Cloudflare's Free-plan WAF rate-limiting rule for `/ask`, `/resolve`, and `/healthz` so flood traffic is stopped before consuming the daily Worker allowance.

## Threat boundaries and honest non-goals

What CivicDesk **protects against**:

- Third-party trackers, ad pixels, Google Fonts telemetry, and client-side XSS (`script-src 'none'`).
- Accidental URL history leaks of typed questions (`POST /ask` instead of `GET ?q=...`).
- Storing user text in a database that could later be subpoenaed or leaked (`spend_periods` has no column for queries, IPs, or timestamps per visitor).

What CivicDesk **cannot protect against on its own**:

- Browser history, shared browser sync, or device keyloggers on a visitor's computer (`Leave this site fast` opens `weather.gov` right away, and `/safety/` explicitly warns visitors that browser history stays intact and links to `thehotline.org` digital safety planning).
- Network-level ISP visibility into DNS/SNI connections (`civicdesk.net`).

See [Privacy and security docs](../docs/privacy-and-security.md) for full details.
