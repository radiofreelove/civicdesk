# Costs

CivicDesk is built so hosting, routing, database ledger reads, and weekly source checks cost `$0.00/month`, and Gemini API usage is bounded to a `$5.00` project cap inside the owner's `$40.00` Google AI Ultra developer credit pool.

## Why Cloudflare Workers Free + D1 Free instead of Firebase Blaze or Cloud Run

1. **No uncapped bandwidth or registry billing:** Firebase Hosting on Blaze charges per GB above free allowance, and Cloud Run requires Artifact Registry storage plus container image retention. Cloudflare Workers Static Assets serves unlimited static asset requests at `$0.00`.
2. **Fail-closed free ceilings and observability:** Workers Free (100,000 invocations/day across the account; over-quota `run_worker_first` paths return HTTP 429 while static directory and safety pages remain free and unlimited), `ASK_RATE_LIMITER` (10 req/60s per IP on `POST /ask` and `POST /resolve`), and D1 Free (5M row reads/day, 100k row writes/day, 5 GB storage) prevent traffic spikes from burning quota or budget. Because `ASK_RATE_LIMITER` runs inside the Worker (and `/healthz` is unthrottled inside the Worker), pairing it with Cloudflare's Free-plan WAF rate-limiting rule protects the daily Worker allowance. Workers observability logs and traces are disabled (`observability.enabled: false`), and R2 is excluded so no paid subscription is required.
3. **Single-row D1 scans:** `spend_periods` uses `period_key TEXT PRIMARY KEY` (`month:2026-12`, `day:2026-12-18`). Each `/ask` reads at most 2 rows and updates 2 rows. Even 10,000 monthly visitor questions scan ~20,000 rows (`< 0.02%` of the monthly D1 free allowance).

## Gemini Decision 2 monthly estimate (10,000 visitor questions)

| Job | Input tokens/call | Output tokens | Monthly calls | Estimated cost |
| --- | --- | --- | --- | --- |
| Front-door 19-question pass (`gemini-decision-2`) | ~1,660 | 0 | 10,000 | `$1.66` |
| Weekly Page Watch + combined source assertions (`gemini-decision-2`) | ~4,000 (changed only) | 0 | ~80 | `$0.04` |
| Cognitive-load PR checks (`gemini-decision-2`) | ~1,200 | 0 | ~50 | `$0.01` |
| Optional back-office draft helper (`gemini-3.5-flash-lite`) | ~2,000 in / ~400 out | 400 | ~30 | `$0.05` |
| **Total monthly estimate** | | | | **`~$1.76`** |

## Guardrail hierarchy

| Layer | Threshold | Triggered action |
| --- | --- | --- |
| 1. Daily front-door cap (D1) | `$0.25/day` | Front door switches to `PlainDartMatcher`; existing day's spend cannot blow monthly budget |
| 2. Monthly soft limit (D1) | `$3.00/month` | Front door switches to `PlainDartMatcher` with a budget-cap notice; `$1.00` remains reserved for weekly watch jobs |
| 3. Monthly hard stop (D1) | `$4.00/month` | All Gemini calls stop until UTC month rollover |
| 4. Google AI Studio project cap | `$5.00/month` | Server-side billing cutoff on the dedicated CivicDesk GCP project |
