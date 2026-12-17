# CivicDesk

A calm, one-box civic wayfinding website where Google Gemini Decision 2 picks the pre-approved route card and never writes a single word a visitor reads.

Built in a single Dart 3.14 pub workspace with zero client-side JavaScript (`script-src 'none'`), pure-CSS auto night mode, UK Home Office plain-language lint rules, and a strictly `$0.00` Cloudflare Workers + D1 + GitHub Actions hosting architecture.

## Why this architecture exists

People navigating court name changes, driver licenses, birth certificates, and protective orders often arrive exhausted, anxious, or under time pressure. Typical AI chatbots invent legal advice, leak personal details in chat logs, or overwhelm visitors with five-agency walls of text.

CivicDesk splits understanding from writing cleanly:

```mermaid
flowchart LR
  Visitor["Visitor browser (zero JS, no cookies)"] -->|"POST /ask"| Edge["Cloudflare Worker (compiled Dart)"]
  Edge -->|"1. Strip emails, phones, SSNs, addresses, 400-char cap"| Scrubber["PiiScrubber"]
  Scrubber -->|"2. Check UTC daily & monthly micro-dollars"| D1["Cloudflare D1 spend_periods"]
  D1 -->|"Under $3/mo & $0.25/day"| D2["Gemini Decision 2 (18 questions, 0 output tokens)"]
  D1 -->|"Over cap or key unset"| Fallback["PlainDartMatcher ($0 deterministic fallback)"]
  D2 -->|"Calibrated probabilities"| Assembler["RouteAssembler (deterministic Dart)"]
  Fallback --> Assembler
  Assembler -->|"HTML Route Pass (Step 1 today + parked steps)"| Visitor
  Routes["Human-reviewed JSON cards in routes/"] -->|"Jaspr static build + embedded bundle"| Edge
  Watch["GitHub Actions weekly Watch CLI"] -->|"SHA-256 diff + PDF assertions"| D2
```

1. **Zero generative text in front of visitors.** Every word shown on a card lives in [routes/](routes/ut/adult-name-change.json) and is checked in CI against 9 UK Home Office plain-language rules.
2. **One Decision 2 call answers 18 independent questions at once.** Rather than forcing mutually exclusive categories that fail when someone needs both a Utah court order and an Idaho birth certificate, one `POST /v1beta/decisions` call evaluates state of residence, birth state, danger, minor-child context, 6 parallel goals, 3 completed prerequisites, 3 barrier triggers (fees, publication privacy fear, missing documents), and cognitive-stress level in a single pass.
3. **One step today, rest parked in order.** When a journey spans multiple offices (court -> Social Security -> DMV -> birth state vital records), CivicDesk puts Step 1 on the active porcelain sheet and tucks Step 2 and Step 3 behind a perforated seam so visitors never have to hold a multi-agency graph in working memory.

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
- **Verify live preview headers once deployed (`preview.civicdesk.net`):**
  ```sh
  curl -sI https://preview.civicdesk.net | grep -iE 'content-security-policy|x-robots-tag|referrer-policy'
  ```

## Cost and budget guardrails

CivicDesk keeps its GCP project limited strictly to the Gemini API inside the owner's `$40.00/month` Google AI Ultra credit pool (shared with Chairside, so CivicDesk carries its own `$5.00` hard AI Studio project cap). Everything else stays `$0.00` on fail-closed tiers:

| Layer | Service and tier | Ceiling and failure mode | Monthly cost |
| --- | --- | --- | --- |
| Static site HTML, fonts, CSS | Cloudflare Workers Static Assets (Free) | Unlimited requests, 20,000 files | `$0.00` |
| `/ask`, `/resolve`, `/healthz` | Cloudflare Workers (Free) | 100,000 invocations/day; falls back to static directory | `$0.00` |
| Spend ledger | Cloudflare D1 (Free) | 5M row reads/day, 100k writes/day; primary-key lookup scans 1 row | `$0.00` |
| Weekly watch, CI, site deploy | GitHub Actions (Public repo) | Free standard Linux runners | `$0.00` |
| Card authoring and diff review | Git JSON PRs + `check_copy` CI | Replaces custom database or admin hosting | `$0.00` |
| Gemini Decision 2 | Paid tier (`$0.10` / 1M input, `$0` output) | D1 pauses AI at `$3/mo` (`$0.25/day`), stops at `$4/mo`, Google caps at `$5/mo` | `~$1.50 to $2.40` |

See [docs/costs.md](docs/costs.md) and [docs/decisions-api-and-budget.md](docs/decisions-api-and-budget.md) for the exact integer micro-dollar arithmetic.

## Documentation and wiki

- Full technical index: [docs/README.md](docs/README.md)
- Skeptical engineer FAQ: [docs/faq.md](docs/faq.md)
- Short tour / GitHub Wiki source: [wiki/Home.md](wiki/Home.md)
- SHA-256 Git repository notes: [wiki/Git-SHA-256-notes.md](wiki/Git-SHA-256-notes.md)
