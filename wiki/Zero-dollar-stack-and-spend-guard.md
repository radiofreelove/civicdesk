# Zero-Dollar Stack and Spend Guard

Hosting CivicDesk has to cost `$0.00/month`, and Gemini API calls must sit inside a strict sub-`$5.00` monthly cap so the owner's `$40.00/month` Google AI Ultra pool stays safe alongside sibling projects.

## Why this architecture fails closed at `$0.00` hosting

CivicDesk avoids cloud services that convert a viral traffic spike into an uncapped egress or compute bill:

| Component | Tier | Limit | Why safe against surprise bills |
| --- | --- | --- | --- |
| Static HTML, CSS, fonts | Cloudflare Workers Static Assets Free | Unlimited static asset requests | Serves static files directly before invoking the Worker (`run_worker_first` excludes `/`, `/assets/*`, `/directory/`, `/safety/`, `/privacy/`) |
| Dynamic edge routing | Cloudflare Workers Free | 100,000 invocations/day (account-wide) | Over-quota `run_worker_first` paths return HTTP 429 while static directory and safety pages stay up; `ASK_RATE_LIMITER` enforces 10 req/60s per IP (`429`) inside the Worker (pair with Cloudflare's Free-plan WAF rate-limiting rule to protect quota) |
| Spend ledger DB | Cloudflare D1 Free | 5,000,000 row reads/day, 100,000 writes/day, 5 GB storage | Keyed by `period_key TEXT PRIMARY KEY` (`month:2026-12`, `day:2026-12-18`); read errors fail closed |
| Weekly link watch & CI | Public GitHub Actions | Free minutes on public repositories | Reproducible `npm ci` deploys; no separate cron server or VM required |
| Observability & tracing | Workers Telemetry | `"traces": { "enabled": false }` | Disables Cloudflare trace span emission and SQL query tracing |
| Object storage (R2) | **Excluded intentionally** | N/A | R2 requires enabling a paid Cloudflare subscription; CivicDesk embeds tiny JSON cards directly into `worker.mjs` and serves assets via Workers Static Assets |

## Four-layer integer micro-dollar SpendGuard

`SpendGuard` ([spend_guard.dart](../packages/civicdesk_decide/lib/src/spend_guard.dart)) never uses floating-point floats for accounting (`1 USD = 1,000,000` micros).

Before calling `gemini-decision-2`:

1. Computes worst-case input tokens conservatively: `ceil(utf8Bytes / 3)`.
2. Reserves worst-case cost at `$0.10 / 1M` input tokens (`ceil(tokens * 100_000 / 1_000_000)` micros, roughly `160` micros = `$0.00016` per `/ask`).
3. Checks the layered caps (and fails closed immediately if D1 read fails):

| Layer | Enforced by | Threshold | What happens when hit |
| --- | --- | --- | --- |
| 1. Daily front-door budget | Cloudflare D1 (`day:YYYY-MM-DD`) | `$0.25/day` (`250,000` micros) | `/ask` switches smoothly to `PlainDartMatcher` (`FallbackReason.budgetCap`); rest of month protected |
| 2. Monthly soft reserve | Cloudflare D1 (`month:YYYY-MM`) | `$3.00/month` (`3,000,000` micros) | `/ask` switches smoothly to `PlainDartMatcher` (`FallbackReason.budgetCap`), leaving `$1.00` reserved for weekly `.gov` watch jobs |
| 3. Monthly hard stop | Cloudflare D1 (`month:YYYY-MM`) | `$4.00/month` (`4,000,000` micros) | All Gemini calls (including watch jobs) halt until UTC month rollover |
| 4. Provider hard cap | Google AI Studio GCP billing | `$5.00/month` | Upstream GCP project billing alert/cutoff blocks API key at provider boundary |

After the HTTP response arrives (or fails with an unknown billing outcome such as timeout, network error, 5xx, or partial reply missing `immediate_danger`), the Worker records the actual `inputTokens` cost (or the conservative pre-flight estimate when outcome is unknown; definitive HTTP `4xx` rejections record `0`; spend write failures never block visitor routing).

## Real numbers at 10,000 questions per month

- **Front-door `/ask` (10,000 calls x ~1,580 input tokens, 0 output):** `~$1.58`
- **Weekly `tools/watch` across changed `.gov` pages/PDFs:** `~$0.04`
- **PR calibration / cognitive checks:** `~$0.01`
- **D1 row scan load at 10,000 `/ask` calls:** ~20,000 reads + ~20,000 writes (`< 0.05%` of the monthly D1 Free budget).
- **Cloudflare invoice:** `$0.00`.

See [Costs specification](../docs/costs.md) and [ADR-0002](../docs/decisions/0002-cloudflare-workers-and-d1.md).
