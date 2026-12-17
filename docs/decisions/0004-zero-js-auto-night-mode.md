# 0004: Zero-JavaScript pure-CSS auto night mode and Day/Auto/Night switch

Date: 2026-12-17
Status: Accepted

## Context

CivicDesk enforces `Content-Security-Policy: script-src 'none'` on all public HTML pages, yet needs core auto night mode for sensory comfort, low light, and dyslexia contrast preference.

## Decision

`site/web/styles.css` defines Daylight tokens on `:root`, switches automatically via `@media (prefers-color-scheme: dark)` and `<meta name="color-scheme" content="light dark">`, and supports manual override via three header radio inputs (`Auto`, `Day`, `Night`) matched with `:root:has(#theme-day:checked)` and `:root:has(#theme-night:checked)`. Associating those radios with `#ask-form` and `#resolve-form` preserves the visitor's choice across form submissions without cookies or JavaScript.

## Consequences

- Zero flash of light theme when OS dark mode is active.
- No scripts, no storage APIs, and no GDPR/cookie state.
