# Privacy and security

## Trust boundaries

| Boundary | What crosses | Control enforced |
| --- | --- | --- |
| Visitor browser to Cloudflare edge | Question via HTTPS POST body (never URL query string) | Zero cookies, zero analytics, zero JavaScript (`script-src 'none'`), `Referrer-Policy: no-referrer` |
| Cloudflare Worker to Gemini Decision 2 | Scrubbed text only (`PiiScrubber`, max 400 chars) | Emails, phones, SSNs, street addresses, Utah grid coordinates, ISO/written dates, and labeled case numbers replaced while keeping common legal words (`circuit court`) and form IDs (`DS-5504`, `SS-5`); Paid API tier only (Google may briefly log abuse checks) |
| Cloudflare Worker to Cloudflare D1 | Per-request `reqId`-scoped reads/writes for UTC month/day keys and integer micro-dollars | `spend_periods` table has no column for question text, IP, or session ID; D1 read errors fail closed to fallback |
| Tiebreaker follow-up (`POST /resolve`) | Base64url `vec` token containing quantized `[0, 1]` probabilities and enum codes | Contains zero visitor text; avoids calling Gemini a second time |
| Public pages to third-party origins | None on load | All fonts and CSS are self-hosted; `Leave this site fast` navigates directly out to `weather.gov` (with caveat that browser history remains) |

## Security headers (`edge/_headers` and Worker responses)

- `Content-Security-Policy: default-src 'none'; script-src 'none'; style-src 'self'; img-src 'self'; font-src 'self'; manifest-src 'self'; base-uri 'none'; form-action 'self'; frame-ancestors 'none'; object-src 'none'; upgrade-insecure-requests`
- `Strict-Transport-Security: max-age=31536000; includeSubDomains`
- `X-Content-Type-Options: nosniff`
- `X-Frame-Options: DENY`
- `Referrer-Policy: no-referrer`
- `Permissions-Policy` disabling camera, microphone, geolocation, payment, USB, and motion sensors.
- `X-Robots-Tag: noindex, nofollow` applied on `preview.civicdesk.net`.

## Runtime guards, rate limits, and telemetry defaults

- `edge/wrangler.jsonc` sets `"traces": { "enabled": false }` so Worker spans, query strings, and D1 SQL query text are never exported to Cloudflare Traces.
- `ASK_RATE_LIMITER` enforces 10 `POST /ask` submissions per 60 seconds per client IP (`429 Retry-After: 60`), keeping static directory and safety pages unaffected.
- `POST /ask` streams request bodies with a hard 4,096-byte cap before UTF-8 decoding (`413`).
- `WorkerFetchHttpClient` enforces an 8-second `AbortController` timeout on Gemini requests, never leaks `GEMINI_API_KEY`, and falls back to `PlainDartMatcher` (`$0.00`).
- `/healthz` returns `{"ok": true, "mode": "..."}` without exposing D1 spend totals.
- `SpendGuard` fails closed to `PlainDartMatcher` at `$0.25/day` or `$3.00/month`.
