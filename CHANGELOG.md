# Changelog

All notable changes to CivicDesk are documented here.

## 0.2.0 (2026-12-18)

- Implemented the **CivicDesk Editorial System** across `civicdesk_model`, `civicdesk_ui`, and `site/web/styles.css` with self-hosted Gelasio, Lato, and Red Hat Mono WOFF2 fonts, the Stitch geometric brand mark (`favicon.svg`), `1px` hairline layout rules, zero shadows/gradients, and a quiet footer zero-JS `Auto / Day / Night` theme control.
- Resolved high-severity routing and safety findings: added `CivicState.other`, honest `OutOfScopeResolution` handling without defaulting to Utah, explicit state selection without pre-checked radio bias, `immediate_danger` 3-way routing (`none`, `physical_danger`, `self_harm`), national-first safety support (`routes/us/national-safety-support.json`), and `988` crisis support (`routes/us/crisis-lifeline-988.json`).
- Expanded `PiiScrubber` for Utah grid coordinates, ISO/written calendar dates, and labeled court case numbers while preserving common court phrases (`circuit court`) and form numbers (`DS-5504`, `SS-5`).
- Verified and updated all official Utah, Idaho, and United States route cards (`2026-12-18`), fixed tappable `tel:`/`sms:`/`mailto:`/`https://` contact links, added `web` and `email` channel support, added `/privacy/` static transparency page, and added quick-exit browser history guidance on safety screens.
- Hardened Cloudflare Worker runtime (`edge/wrangler.jsonc`, `edge/tool/build_worker.dart`, `edge/worker/bin/worker.dart`): disabled Workers traces (`traces.enabled: false`), added `ASK_RATE_LIMITER` (`429 Retry-After: 60`), per-request D1 bindings, fail-closed D1 reads, fault-tolerant spend writes, 8-second Gemini `AbortController` timeout, streaming 4,096-byte body caps, slim `/healthz` output, and reproducible `npm ci` deployment via `edge/package-lock.json`.

## 0.1.0 (2026-12-17)

- Initial public SHA-256 repository and Dart 3.14 pub workspace.
- Core packages: `civicdesk_model`, `civicdesk_rules` (UK Home Office plain-language linter), `civicdesk_decide` (18-question Gemini Decision 2 client, PII scrubber, integer micro-dollar spend guard, Route Pass assembler), `civicdesk_match` (zero-AI typo-tolerant fallback), and `civicdesk_ui`.
- Zero-JS Jaspr static site generator with self-hosted WOFF2 fonts and pure-CSS Daylight, Auto, and Night mode.
- Compiled-Dart Cloudflare Worker with D1 spend ledger deployed to `preview.civicdesk.net`.
- Seed Utah, federal, and cross-state Idaho birth-certificate route cards in `routes/`.
- Full engineering documentation in `docs/` and synchronized `wiki/` pages.
