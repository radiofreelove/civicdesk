# Privacy and security

## Trust boundaries

| Boundary | What crosses | Control enforced |
| --- | --- | --- |
| Visitor browser to Cloudflare edge | Question via HTTPS POST body (never URL query string) | Zero cookies, zero analytics, zero JavaScript (`script-src 'none'`), `Referrer-Policy: no-referrer` |
| Cloudflare Worker to Gemini Decision 2 | Scrubbed text only (`PiiScrubber`, max 400 chars) | Emails, phone numbers, SSNs, street addresses, dates of birth, and 5+ digit numbers replaced before sending; Paid tier only |
| Cloudflare Worker to Cloudflare D1 | UTC month/day string keys and integer micro-dollars | `spend_periods` table has no column for question text, IP, or session ID |
| Tiebreaker follow-up (`POST /resolve`) | Base64url `vec` token containing quantized `[0, 1]` probabilities and enum codes | Contains zero visitor text; avoids calling Gemini a second time |
| Public pages to third-party origins | None on load | All fonts and CSS are self-hosted; `Leave this site fast` navigates directly out to `weather.gov` |

## Security headers (`edge/_headers` and Worker responses)

- `Content-Security-Policy: default-src 'none'; script-src 'none'; style-src 'self'; img-src 'self'; font-src 'self'; manifest-src 'self'; base-uri 'none'; form-action 'self'; frame-ancestors 'none'; object-src 'none'; upgrade-insecure-requests`
- `Strict-Transport-Security: max-age=31536000; includeSubDomains`
- `X-Content-Type-Options: nosniff`
- `X-Frame-Options: DENY`
- `Referrer-Policy: no-referrer`
- `Permissions-Policy` disabling camera, microphone, geolocation, payment, USB, and motion sensors.
- `X-Robots-Tag: noindex, nofollow` applied on `preview.civicdesk.net`.

## Body limits and fail-closed defaults

- `POST /ask` rejects bodies larger than 4,096 bytes (`413`).
- `WorkerFetchHttpClient` never leaks `GEMINI_API_KEY`; errors are redacted and fall back transparently to `PlainDartMatcher` (`$0.00`).
- `SpendGuard` fails closed to `PlainDartMatcher` at `$0.25/day` or `$3.00/month`.
- Zone WAF method allowlist permits `GET`, `HEAD`, `OPTIONS`, and `POST` strictly on `/ask` and `/resolve`, with `disable_rum: true` enforced at the edge.
