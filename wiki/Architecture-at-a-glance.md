# Architecture at a Glance

CivicDesk is a single Dart 3.14 pub workspace ([pubspec.yaml](../pubspec.yaml)) whose packages power static HTML generation, the Cloudflare Worker runtime, and weekly GitHub Actions maintenance tools without duplicating business logic or UI templates.

## Request flow on Cloudflare

```text
GET  /                    -> Cloudflare Workers Static Assets (HTML + self-hosted CSS + WOFF2, $0.00)
GET  /directory/          -> Static card index built by Jaspr at deploy time ($0.00)
GET  /safety/             -> Static national hotline hub with 988 & Utah cross-links ($0.00)
GET  /privacy/            -> Static plain-language privacy & API retention page ($0.00)
POST /ask                 -> edge/worker.dart (compiled to JS via dart compile js -O2)
  1. ASK_RATE_LIMITER checks 10 requests / 60s per client IP (429 Retry-After: 60)
     (production/preview hostnames fail closed to offline matcher if limiter missing)
  2. Stream-bound body reader stops above 4,096 bytes before decoding (413)
  3. PiiScrubber pre-caps at 400 chars and strips emails, phones, SSNs, PO Boxes, street and Utah grid addresses, dates, docket IDs, and self-introduced names
  4. SpendGuard runs per-request D1 reads (month:YYYY-MM and day:YYYY-MM-DD); read errors fail closed
  5. If inside $0.25/day and $3.00/mo: 1 call to gemini-decision-2 (19 questions, 8s AbortController timeout, 0 out tokens)
     Else (capped, missing key, D1 error, or network fault): PlainDartMatcher runs locally at $0.00
  6. RouteAssembler resolves safety/988, state disambiguation, out-of-scope, tiebreaker, or ordered Route Pass
  7. Shared civicdesk_ui HTML5 AST renders the response with footer Day/Auto/Night preserved
GET  /ask, GET /resolve   -> Calm front door with a clear notice that answers are not saved in URLs (200)
POST /resolve             -> Same 10/60s rate limit + stateless DecisionVector token (zero second Gemini call)
GET  /healthz             -> Returns {"ok":true,"mode":"..."} without exposing spend totals
```

## Workspace packages and why each boundary exists

| Package | Location | Purpose | Platform rule |
| --- | --- | --- | --- |
| `civicdesk_model` | [packages/civicdesk_model](../packages/civicdesk_model/pubspec.yaml) | Editorial palette hexes, WCAG 2.x luminance math, `RouteCard` JSON model + SHA-256 digest | Pure Dart |
| `civicdesk_rules` | [packages/civicdesk_rules](../packages/civicdesk_rules/pubspec.yaml) | Nine deterministic plain-language and UK Home Office checks + `check_copy` CLI | Core rules pure Dart; CLI reads files |
| `civicdesk_decide` | [packages/civicdesk_decide](../packages/civicdesk_decide/pubspec.yaml) | `PiiScrubber`, `SpendGuard`, compact `DecisionVector` codec, `Decision2Client`, `RouteAssembler` | Pure Dart + `package:http` |
| `civicdesk_match` | [packages/civicdesk_match](../packages/civicdesk_match/pubspec.yaml) | Typo-tolerant fallback classifier (`PlainDartMatcher`) producing `DecisionVector` | Pure Dart |
| `civicdesk_ui` | [packages/civicdesk_ui](../packages/civicdesk_ui/pubspec.yaml) | Typed `UiNode` HTML5 AST (`CivicPages`) shared across Jaspr and Worker | Zero `dart:io`, zero globals |
| `civicdesk_site` | [site](../site/pubspec.yaml) | Jaspr static builder producing `/build/site/` HTML, hashed CSS, `manifest.json` | Native build CLI |
| `civicdesk_edge_worker` | [edge/worker](../edge/worker/pubspec.yaml) | Cloudflare Worker entrypoint + `WorkerFetchHttpClient` over `AbortController` `fetch` | `dart compile js -O2` |
| `civicdesk_watch` | [tools/watch](../tools/watch/pubspec.yaml) | Weekly `.gov` SHA-256 check + Decision 2 per-card assertions | GitHub Actions CLI |
| `civicdesk_calibrate` | [tools/calibrate](../tools/calibrate/pubspec.yaml) | Calibration harness checking cutoffs and requiring `dangerRecall == 100%` | Local/CI CLI |
| `repo_check` | [tools/repo_check](../tools/repo_check/pubspec.yaml) | Verifies house style, valid markdown links, SHA-pinned actions, banned imports | CI gate |

## Eliminating `dart:io` and template drift

A frequent source of bugs in SSR-plus-edge web apps is running one template language for static pages and string concatenation in an edge worker.

Here, `civicdesk_ui` returns immutable `UiNode` values ([ui_node.dart](../packages/civicdesk_ui/lib/src/ui_node.dart)). During deploy builds (`npm ci` via `edge/package-lock.json`), `site/lib/src/jaspr_bridge.dart` compiles `UiNode` into static HTML through Jaspr; at runtime inside Cloudflare V8, `edge/worker` serializes the exact same `UiNode` tree directly to HTML bytes. `tools/repo_check` fails CI if `dart:io` is ever imported inside `civicdesk_ui` or `edge/worker`.

## Solving `package:http` inside `dart compile js`

When Dart compiles to JavaScript, `package:http`'s browser implementation expects `XMLHttpRequest`, which Cloudflare Workers do not provide. Instead of forking API code, [fetch_http_client.dart](../edge/worker/lib/src/fetch_http_client.dart) implements `WorkerFetchHttpClient extends http.BaseClient` directly on top of `globalThis.fetch` using `dart:js_interop` and an 8-second `AbortController` timeout. The same `Decision2Client` code runs on Dart VM and Cloudflare Workers.

See [Architecture specification](../docs/architecture.md) and [ADR-0001](../docs/decisions/0001-dart-pub-workspace.md).
