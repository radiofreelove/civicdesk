# Changelog

All notable changes to CivicDesk are documented here.

## 0.1.0 (2026-12-17)

- Initial public SHA-256 repository and Dart 3.14 pub workspace.
- Core packages: `civicdesk_model`, `civicdesk_rules` (UK Home Office plain-language linter), `civicdesk_decide` (18-question Gemini Decision 2 client, PII scrubber, integer micro-dollar spend guard, Route Pass assembler), `civicdesk_match` (zero-AI typo-tolerant fallback), and `civicdesk_ui`.
- Zero-JS Jaspr static site generator with self-hosted WOFF2 fonts and pure-CSS Daylight, Auto, and Night mode.
- Compiled-Dart Cloudflare Worker with D1 spend ledger deployed to `preview.civicdesk.net`.
- Seed Utah, federal, and cross-state Idaho birth-certificate route cards in `routes/`.
- Full engineering documentation in `docs/` and synchronized `wiki/` pages.
