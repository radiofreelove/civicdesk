# Verify It Yourself

Every claim in this repository can be tested locally with standard Dart and Node tooling without setting up a Google Cloud key or Cloudflare account.

## Prerequisites

- Dart SDK `^3.14.0`
- Node.js `>= 22`
- Git `>= 2.41` (native SHA-256 object format support)

## Full local verification sequence

Run from the repository root:

```sh
dart pub get
dart format --output=none --set-exit-if-changed .
dart analyze --fatal-infos
dart run packages/civicdesk_rules/bin/check_copy.dart --example
dart run packages/civicdesk_rules/bin/check_copy.dart --cards routes
dart run civicdesk_calibrate:calibrate --cards routes
dart run tools/repo_check/bin/repo_check.dart
dart run civicdesk_site:build
dart run edge/tool/build_worker.dart
node edge/test/worker_runtime_test.mjs
```

## Workspace unit tests

Run `dart test` inside each workspace package directory:

```sh
for pkg in packages/civicdesk_model packages/civicdesk_rules packages/civicdesk_decide packages/civicdesk_match packages/civicdesk_ui site tools/watch tools/calibrate tools/repo_check; do
  (cd "$pkg" && dart test)
done
```

## What each check proves

| Command | Proof |
| --- | --- |
| `packages/civicdesk_model` tests | Editorial Daylight & Night WCAG AA/AAA contrast ratios and `RouteCard` SHA-256 digest computation |
| `packages/civicdesk_rules` tests + `check_copy.dart` | All 9 UK Home Office & plain-language rules enforced against every file under `routes/` |
| `packages/civicdesk_decide` tests | `PiiScrubber` redaction, `SpendGuard` micro-dollar limits, compact `vec` round-trip, out-of-scope and 988/safety `RouteAssembler` behavior |
| `packages/civicdesk_match` tests | Typo-tolerant fallback scoring works offline with exact danger cues and out-of-scope state matching |
| `site/test/site_test.dart` | Zero `<script` tags across all built HTML pages (including `/privacy/` and national `/safety/`), Editorial fonts bundled, single `<h1>`, `main#main-content`, no italics/underlines |
| `edge/test/worker_runtime_test.mjs` | Compiled JS Worker (`edge/build/worker.mjs`) rejects >4 KB bodies (`413`), rate-limits (`429`), scrubs PII before `fetch()`, enforces 8s timeout, fails closed on D1 errors, omits spend numbers on `/healthz`, and routes crisis/out-of-scope inputs safely |
| `tools/repo_check` | Zero em/en dashes, curly quotes, or emoji; valid markdown links; SHA-pinned GitHub Actions; zero `dart:io` in `civicdesk_ui` or `edge/worker` |
| `tools/calibrate` | Safety cutoff (`immediate_danger >= 0.20`) maintains 100% recall and primary routing accuracy across all 34 calibration scenarios |

## Checking a live deployment

Inspect headers and confirm `script-src 'none'` is enforced on static assets and dynamic routes:

```sh
curl -sI https://civicdesk.net/
curl -s https://civicdesk.net/healthz
curl -sS -X POST -d "question=need+to+update+Utah+driver+license" https://civicdesk.net/ask | grep -i "<script" || echo "Zero script tags confirmed"
```

See [Development docs](../docs/development.md) and [Roadmap](../docs/roadmap.md).
