# 0004: Zero-JavaScript pure-CSS auto night mode and footer theme switch

Date: 2026-12-18
Status: Accepted

## Context

CivicDesk enforces `Content-Security-Policy: script-src 'none'` on all public HTML pages, yet needs core auto night mode for sensory comfort, low light, and dyslexia contrast preference without cluttering the quick-exit safety header.

## Decision

`site/web/styles.css` defines CivicDesk Editorial System Daylight (`#F9F9FF` / `#002550`) and Dark (`#0D131F` / `#A9C7FF`) tokens on `:root`, switches automatically via `@media (prefers-color-scheme: dark)`, `<meta name="color-scheme" content="light dark">`, and CSS `light-dark(...)`, and supports manual override via three quiet footer radio inputs (`Auto`, `Day`, `Night`) in `.site-footer` matched with `:root:has(#theme-day:checked)` and `:root:has(#theme-night:checked)`. Associating those radios with `#ask-form` and `#resolve-form` preserves the visitor's choice across form submissions without cookies or JavaScript.

## Consequences

- Zero flash of light theme when OS dark mode is active, while keeping `"Leave this site fast"` isolated and unambiguous in the top header.
- No scripts, no storage APIs, and no GDPR/cookie state.
