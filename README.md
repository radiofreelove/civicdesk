# CivicDesk

A calm, one-box civic wayfinding website where Google Gemini Decision 2 picks pre-approved route cards and never writes a single word a visitor reads.

Built in a single Dart 3.14 pub workspace with zero client-side JavaScript (`script-src 'none'`), pure-CSS auto night mode, UK Home Office plain-language lint rules, and a `$0.00` Cloudflare Workers + D1 + GitHub Actions hosting architecture.

## Why this architecture exists

People navigating court name changes, driver licenses, birth certificates, crisis support, and protective orders often arrive exhausted, anxious, or under time pressure. Typical AI chatbots invent legal advice, leak personal details in chat logs, or overwhelm visitors with five-agency walls of text.

CivicDesk splits understanding from writing cleanly:

```mermaid
flowchart LR
  Visitor["Visitor browser (zero JS, no cookies)"] -->|"POST /ask (10/min rate limit, 4 KB cap)"| Edge["Cloudflare Worker (compiled Dart)"]
  Edge -->|"1. Strip emails, phones, SSNs, addresses, dates, cases, 400-char cap"| Scrubber["PiiScrubber"]
  Scrubber -->|"2. Fail-closed UTC daily & monthly spend read"| D1["Cloudflare D1 spend_periods"]
  D1 -->|"Under $3/mo & $0.25/day"| D2["Gemini Decision 2 (19 questions, 0 output tokens)"]
  D1 -->|"Over cap, key unset, D1 error, or 8s timeout"| Fallback["PlainDartMatcher ($0 deterministic fallback)"]
  D2 -->|"Calibrated probabilities"| Assembler["RouteAssembler (deterministic Dart)"]
  Fallback --> Assembler
  Assembler -->|"Safety/988, Out-of-Scope, State Picker, or Route Pass"| Visitor
  Routes["Human-reviewed JSON cards in routes/"] -->|"Jaspr static build + embedded bundle"| Edge
  Watch["GitHub Actions weekly Watch CLI"] -->|"SHA-256 diff + combined source assertions"| D2
```

1. **Zero generative text in front of visitors.** Every word shown on a card lives in [routes/](routes/ut/adult-name-change.json) and is checked in CI against 9 UK Home Office plain-language rules.
2. **One Decision 2 call answers 19 structured questions at once.** Rather than forcing mutually exclusive categories that fail when someone needs both a Utah court order and an Idaho birth certificate, one `POST /v1beta/decisions` call evaluates residence state, birth state, language, 3-way immediate danger (`none`, `physical_danger`, `self_harm`), minor-child context, 6 parallel goals, 4 completed prerequisites (including `done_marriage_cert`), 3 barrier triggers (fees, publication privacy fear, missing documents), and cognitive-stress level in a single pass.
3. **One step today, rest parked in order.** When a journey spans multiple offices (court -> Social Security -> DLD -> birth state vital records -> passport), CivicDesk shows Step 1 on the main editorial panel and lists all remaining steps calmly in exact order below a hairline divider. When a visitor lives outside covered states, CivicDesk states scope boundaries honestly and links to United States federal guides instead of defaulting to Utah.

## What you can verify yourself in 60 seconds

You do not need an API key, cloud account, or Node framework to inspect the claims:

- **Run the UK Home Office plain-language linter on worked examples and real cards:**
  ```sh
  dart pub get
  dart run packages/civicdesk_rules/bin/check_copy.dart --example
  dart run packages/civicdesk_rules/bin/check_copy.dart --cards routes
  ```
- **Check the calibration suite offline (danger recall must equal 100%):**
  ```sh
  dart run civicdesk_calibrate:calibrate --cards routes
  ```
- **Inspect the static build for zero `<script` tags and verify the single CSP:**
  ```sh
  dart run civicdesk_site:build
  grep -rli '<script' site/build/site && echo "FAIL" || echo "PASS: zero script tags"
  ```
- **Compile the Dart Cloudflare Worker and run the Node 22 runtime suite against a mock D1 database:**
  ```sh
  dart run edge/tool/build_worker.dart
  node edge/test/worker_runtime_test.mjs
  ```
- **Verify live production headers (`civicdesk.net`):**
  ```sh
  curl -sI https://civicdesk.net | grep -iE 'content-security-policy|referrer-policy|strict-transport-security'
  ```

## Cost and budget guardrails

CivicDesk keeps its GCP project limited strictly to the Gemini API inside the owner's `$40.00/month` Google AI Ultra credit pool (with a dedicated `$5.00` hard AI Studio project cap). Everything else stays `$0.00` on fail-closed tiers:

| Layer | Service and tier | Ceiling and failure mode | Monthly cost |
| --- | --- | --- | --- |
| Static site HTML, fonts, CSS | Cloudflare Workers Static Assets (Free) | Unlimited requests, 20,000 files | `$0.00` |
| `/ask`, `/resolve`, `/healthz` | Cloudflare Workers (Free) | 100,000 invocations/day; `ASK_RATE_LIMITER` (10 req/60s per IP); over-quota dynamic paths return HTTP 429 while static directory and safety pages stay up | `$0.00` |
| Spend ledger | Cloudflare D1 (Free) | 5M row reads/day, 100k writes/day; fails closed to fallback matcher on read error | `$0.00` |
| Weekly watch, CI, site deploy | GitHub Actions (Public repo) | Free standard Linux runners; reproducible `npm ci` deploys | `$0.00` |
| Card authoring and diff review | Git JSON PRs + `check_copy` CI | Replaces custom database or admin hosting | `$0.00` |
| Gemini Decision 2 | Paid tier (`$0.10` / 1M input, `$0` output) | D1 pauses AI at `$3/mo` (`$0.25/day`), stops at `$4/mo`, Google caps at `$5/mo` | `~$1.50 to $2.40` |

See [docs/costs.md](docs/costs.md) and [docs/decisions-api-and-budget.md](docs/decisions-api-and-budget.md) for the exact integer micro-dollar arithmetic.

## Documentation and wiki

- Full technical index: [docs/README.md](docs/README.md)
- Skeptical engineer FAQ: [docs/faq.md](docs/faq.md)
- Short tour / GitHub Wiki source: [wiki/Home.md](wiki/Home.md)
- SHA-256 Git repository notes: [wiki/Git-SHA-256-notes.md](wiki/Git-SHA-256-notes.md)
