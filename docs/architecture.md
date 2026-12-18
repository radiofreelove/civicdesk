# Architecture

CivicDesk runs inside a single Dart 3.14 pub workspace so models, plain-language rules, routing logic, and UI components are defined once and shared across static site generation, the edge Cloudflare Worker, and GitHub Actions CLIs.

## Workspace layout

```text
civicdesk/
  config/gemini_models.json          Model pricing and micro-dollar spend limits
  routes/                            Verified plain-language JSON route cards
  packages/
    civicdesk_model/                 Editorial palette tokens, WCAG contrast math, RouteCard JSON
    civicdesk_rules/                 9 UK Home Office and plain-language rules + CLI
    civicdesk_decide/                PII scrubber, Decision 2 HTTP client, SpendGuard, RouteAssembler
    civicdesk_match/                 Zero-AI typo-tolerant fallback matcher
    civicdesk_ui/                    Pure-Dart HTML5 AST shared by site and Worker
  site/                              Jaspr static site generator (zero JS output)
  edge/
    migrations/0001_spend_ledger.sql Cloudflare D1 schema (aggregate counters only)
    package-lock.json                Pinned Wrangler lockfile for npm ci deploys
    worker/                          dart:js_interop Worker entrypoint compiled via dart compile js
    tool/build_worker.dart           Generates embedded bundle + compiles edge/build/worker.mjs
    test/worker_runtime_test.mjs     Node 22 runtime test against mock D1, rate limiter & fetch
  tools/
    watch/                           SHA-256 .gov drift watcher + Decision 2 assertions
    calibrate/                       Offline & cutoff calibration harness
    repo_check/                      House style, markdown link, SHA-pin, banned-import checker
  docs/                              Detailed technical documentation and ADRs
  wiki/                              Short tour synced to GitHub Wiki
```

## Single source of truth across static and edge

A common failure mode in zero-JS static-plus-edge apps is drift between static pages built at deploy time and dynamic HTML returned from `/ask`.

CivicDesk eliminates that drift by keeping `packages/civicdesk_ui` 100% free of `dart:io` and framework globals:

- During `dart run civicdesk_site:build`, `site/lib/src/jaspr_bridge.dart` converts each `UiNode` tree from `CivicPages` into Jaspr `Component` elements and renders static HTML files (`index.html`, `/directory/`, `/safety/`, `/how-it-works/`, `/privacy/`, and canonical card pages), along with `/assets/styles.<hash>.css` and `/assets/manifest.json`.
- During `dart run edge/tool/build_worker.dart`, the build embeds `routes/**/*.json`, `config/gemini_models.json`, and the hashed stylesheet path from `manifest.json` into `edge/worker/lib/src/embedded_bundle.g.dart`, compiles `edge/worker/bin/worker.dart` with `dart compile js -O2`, and emits `edge/build/worker.mjs`.
- At runtime on Cloudflare, static assets are served directly by Workers Static Assets (`ASSETS`), while `run_worker_first` intercepts only `/ask`, `/resolve`, and `/healthz`, using a per-request D1 map and `ASK_RATE_LIMITER`.

## Bridging `package:http` in Cloudflare Workers

When Dart compiles to JavaScript (`dart compile js`), default `package:http` browser clients attempt to use `XMLHttpRequest`, which does not exist in Cloudflare Workers V8 isolates. `edge/worker/lib/src/fetch_http_client.dart` implements `WorkerFetchHttpClient extends http.BaseClient` backed by an `AbortController`-bounded `globalThis.fetch(...)` wrapper (8-second timeout) via `dart:js_interop`, keeping `Decision2Client` identical across native Dart CLIs and Cloudflare Workers.
