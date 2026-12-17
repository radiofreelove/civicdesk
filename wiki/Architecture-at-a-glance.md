# Architecture at a Glance

CivicDesk is a single Dart 3.14 pub workspace ([pubspec.yaml](../pubspec.yaml)) whose packages power static HTML generation, the Cloudflare Worker runtime, and weekly GitHub Actions maintenance tools without duplicating business logic or UI templates.

## Request flow on Cloudflare

```text
GET  /                    -> Cloudflare Workers Static Assets (HTML + self-hosted CSS + WOFF2, $0.00)
GET  /directory/          -> Static card index built by Jaspr at deploy time ($0.00)
GET  /safety/             -> Static crisis/protective-order screen ($0.00)
POST /ask                 -> edge/worker.dart (compiled to JS via dart compile js -O2)
  1. Reject bodies > 4,096 bytes (413)
  2. PiiScrubber strips emails, phones, SSNs, addresses, DOBs, 5+ digit numbers
  3. SpendGuard checks D1 (period keys month:YYYY-MM and day:YYYY-MM-DD)
  4. If inside $0.25/day and $3.00/mo: 1 call to gemini-decision-2 (18 numerical answers, 0 out tokens)
     Else (capped, missing key, or network fault): PlainDartMatcher runs locally at $0.00
  5. RouteAssembler resolves safety, state disambiguation, tiebreaker, or 1-3 step Route Pass
  6. Shared civicdesk_ui HTML5 AST renders the response with header Day/Auto/Night preserved
POST /resolve             -> Stateless base64url DecisionVector token (zero second Gemini call)
GET  /healthz             -> Returns {"ok":true,...} without touching GEMINI_API_KEY
```

## Workspace packages and why each boundary exists

| Package | Location | Purpose | Platform rule |
| --- | --- | --- | --- |
| `civicdesk_model` | [packages/civicdesk_model](../packages/civicdesk_model/pubspec.yaml) | Palette hexes, WCAG 2.x luminance math, `RouteCard` JSON model + SHA-256 digest | Pure Dart |
| `civicdesk_rules` | [packages/civicdesk_rules](../packages/civicdesk_rules/pubspec.yaml) | Nine deterministic plain-language and UK Home Office checks + `check_copy` CLI | Core rules pure Dart; CLI reads files |
| `civicdesk_decide` | [packages/civicdesk_decide](../packages/civicdesk_decide/pubspec.yaml) | `PiiScrubber`, `SpendGuard`, compact `DecisionVector` codec, `Decision2Client`, `RouteAssembler` | Pure Dart + `package:http` |
| `civicdesk_match` | [packages/civicdesk_match](../packages/civicdesk_match/pubspec.yaml) | Typo-tolerant fallback classifier (`PlainDartMatcher`) producing `DecisionVector` | Pure Dart |
| `civicdesk_ui` | [packages/civicdesk_ui](../packages/civicdesk_ui/pubspec.yaml) | Typed `UiNode` HTML5 AST (`CivicPages`) shared across Jaspr and Worker | Zero `dart:io`, zero globals |
| `civicdesk_site` | [site](../site/pubspec.yaml) | Jaspr static builder producing `/build/site/` HTML, hashed CSS, `manifest.json` | Native build CLI |
| `civicdesk_edge_worker` | [edge/worker](../edge/worker/pubspec.yaml) | Cloudflare Worker entrypoint + `WorkerFetchHttpClient` over `globalThis.fetch` | `dart compile js -O2` |
| `civicdesk_watch` | [tools/watch](../tools/watch/pubspec.yaml) | Weekly `.gov` SHA-256 check + Decision 2 per-card assertions | GitHub Actions CLI |
| `civicdesk_calibrate` | [tools/calibrate](../tools/calibrate/pubspec.yaml) | Calibration harness checking cutoffs and requiring `dangerRecall == 100%` | Local/CI CLI |
| `repo_check` | [tools/repo_check](../tools/repo_check/pubspec.yaml) | Verifies house style, valid markdown links, SHA-pinned actions, banned imports | CI gate |

## Eliminating `dart:io` and template drift

A frequent source of bugs in SSR-plus-edge web apps is running one template language for static pages and string concatenation in an edge worker.

Here, `civicdesk_ui` returns immutable `UiNode` values ([ui_node.dart](../packages/civicdesk_ui/lib/src/ui_node.dart)). During deploy builds, `site/lib/src/jaspr_bridge.dart` compiles `UiNode` into static HTML through Jaspr; at runtime inside Cloudflare V8, `edge/worker` serializes the exact same `UiNode` tree directly to HTML bytes. `tools/repo_check` fails CI if `dart:io` is ever imported inside `civicdesk_ui` or `edge/worker`.

## Solving `package:http` inside `dart compile js`

When Dart compiles to JavaScript, `package:http`'s browser implementation expects `XMLHttpRequest`, which Cloudflare Workers do not provide. Instead of forking API code, [fetch_http_client.dart](../edge/worker/lib/src/fetch_http_client.dart) implements `WorkerFetchHttpClient extends http.BaseClient` directly on top of `globalThis.fetch` using `dart:js_interop`. The same `Decision2Client` binary runs identically on Dart VM (CLI tests, `tools/watch`, `tools/calibrate`) and Cloudflare Workers.

See [Architecture specification](../docs/architecture.md) and [ADR-0001](../docs/decisions/0001-dart-pub-workspace.md).
