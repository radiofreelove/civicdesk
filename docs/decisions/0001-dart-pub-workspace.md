# 0001: One Dart pub workspace for site, Worker, and tools

Date: 2026-12-17
Status: Accepted

## Context

CivicDesk shares data models, plain-language lint rules, spend-guard math, routing logic, and HTML rendering across static build scripts, a Cloudflare Worker, and GitHub Actions CLIs. Maintaining parallel TypeScript and Dart implementations would risk divergence in cutoff thresholds or HTML structure.

## Decision

All packages, the Jaspr static site generator (`site/`), the compiled-Dart Cloudflare Worker (`edge/worker`), and CLI tools (`tools/`) live in one Dart 3.14 pub workspace with strict analyzer rules (`analysis_options.yaml`).

## Consequences

- `civicdesk_ui`, `civicdesk_model`, `civicdesk_decide`, and `civicdesk_match` cannot import `dart:io`. `tools/repo_check` enforces this in CI.
- `edge/worker` uses `dart:js_interop` with `dart compile js -O2` and bridges `package:http` directly to `globalThis.fetch` so `XMLHttpRequest` is never required.
