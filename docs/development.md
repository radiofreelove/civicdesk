# Development

## Prerequisites

- Dart SDK `^3.14.0` (bundled with Flutter `3.50.3` or standalone Dart)
- Node.js `>= 22` (for local Cloudflare Worker runtime tests and Wrangler deploys)
- Git `>= 2.30` (`>= 2.41` recommended for cloning empty SHA-256 repositories)

## SHA-256 Git repository notes

`radiofreelove/civicdesk` uses Git's `sha256` object format (64-character commit hashes). Standard `git clone https://github.com/radiofreelove/civicdesk.git` detects SHA-256 automatically. If you ever run `git init` manually before fetching, pass `--object-format=sha256`.

## Everyday verification commands

```sh
dart pub get
dart format --output=none --set-exit-if-changed .
dart analyze --fatal-infos
dart run packages/civicdesk_rules/bin/check_copy.dart --cards routes
dart run tools/repo_check/bin/repo_check.dart
dart run civicdesk_site:build
dart run edge/tool/build_worker.dart
node edge/test/worker_runtime_test.mjs
```

Run tests in any workspace package with `dart test` inside its directory.
