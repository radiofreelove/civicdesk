# CivicDesk documentation

Every markdown file under `docs/` is listed here; `tools/repo_check` fails CI if any page is unlinked.

## Start here

- [README](../README.md): project overview, 60-second verification commands, and cost summary.
- [Product overview](overview.md): who CivicDesk helps, the one-step Route Pass model, honest state boundaries, and strict non-goals.
- [FAQ for skeptics](faq.md): honest answers on Gemini Decision 2 reliability, Cloudflare free tiers, zero-JS trade-offs, and privacy boundaries.
- [Roadmap](roadmap.md): phased build gates, current status, and live verification evidence.

## Architecture and AI

- [Architecture](architecture.md): single Dart workspace layout, shared AST across Jaspr and Cloudflare Workers, and data flow.
- [Decisions API and budget](decisions-api-and-budget.md): the 19-question `gemini-decision-2` call (`noul`, `choice`, `score`), 3-way danger routing, and micro-dollar spend guard math.
- [Back-office watch and calibration](back-office-watch.md): HTTP status checks, SHA-256 `.gov` fingerprinting, combined Decision 2 source assertions, and offline calibration benchmarks.

## Language, design, and accessibility

- [Plain language and UK Home Office rules](plain-language-and-rules.md): all 9 deterministic linter checks mapped to the UK Home Office Accessibility Posters.
- [Design system](design-system.md): CivicDesk Editorial System Daylight and Night palettes, mathematical WCAG 2.2 AA/AAA contrast pairs, self-hosted Gelasio/Lato/Red Hat Mono fonts, and zero-JS CSS auto night mode.
- [Accessibility](accessibility.md): keyboard navigation, screen readers, dyslexia formatting, anxiety expectations, deaf channels, and testing checks.

## Operations, privacy, and costs

- [Privacy and security](privacy-and-security.md): PII scrubbing rules, CSP headers, Worker rate limiting and fail-closed telemetry settings, D1 schema minimalism, and threat boundaries.
- [Costs](costs.md): unit pricing, D1 row-scan math, and the `$0.00` fail-closed hosting model.
- [Development](development.md): Dart 3.14 setup, SHA-256 Git repository notes, building the Worker, and running all test suites.
- [Owner setup checklist](setup/accounts.md): Google AI Studio caps, `GEMINI_API_KEY` Worker secret, GitHub wiki initialization, apex domains, and `www.civicdesk.net` 301 redirect.

## Architecture decision records

- [0000: ADR template](decisions/0000-template.md)
- [0001: One Dart pub workspace for site, Worker, and tools](decisions/0001-dart-pub-workspace.md)
- [0002: Host on Cloudflare Workers Static Assets, D1 Free, and GitHub Actions](decisions/0002-cloudflare-workers-and-d1.md)
- [0003: Center on Gemini Decision 2 and forbid visitor-facing LLM text](decisions/0003-decision-2-only-no-visitor-llm-text.md)
- [0004: Zero-JavaScript pure-CSS auto night mode and footer theme switch](decisions/0004-zero-js-auto-night-mode.md)
- [0005: Initialize public repository with SHA-256 Git object format](decisions/0005-sha256-git-object-format.md)
- [0006: Enforce UK Home Office accessibility and plain-language rules in CI](decisions/0006-uk-home-office-plain-language-rules.md)
