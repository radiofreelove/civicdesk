# Auto Night Mode Without JavaScript

Most dark-mode toggles inject a small `<script>` tag into `<head>` to avoid a bright white flash while `localStorage` loads. Because CivicDesk ships `Content-Security-Policy: script-src 'none'`, it solves auto night mode and manual overrides purely in HTML5 and CSS.

## Layer 1: Browser and OS automatic night mode

Every page starts with two declarations before the first paint:

1. `<meta name="color-scheme" content="light dark">` in `<head>`.
2. `:root { color-scheme: light dark; }`, `light-dark(...)`, and `@media (prefers-color-scheme: dark)` in [styles.css](../site/web/styles.css).

When the operating system or browser prefers dark appearance, the browser initializes a dark canvas and switches every `--cd-*` custom property (`--cd-surface: #0D131F`, `--cd-surface-lowest: #080E1A`, `--cd-on-surface: #DDE2F3`, `--cd-primary: #A9C7FF`) before rendering a single pixel.

## Layer 2: Manual `Auto / Day / Night` switch tucked into the footer

Some dyslexic readers find dark backgrounds create halation and always want daylight contrast, even if their laptop is in dark mode. Other visitors in quiet or dark rooms want night colors immediately.

The `.site-footer` holds three standard radio inputs (`#theme-auto`, `#theme-day`, `#theme-night`) visually tucked away from the `"Leave this site fast"` header safety control and styled purely via CSS `:has()`:

```css
:root:has(#theme-day:checked) {
  color-scheme: light;
  --cd-surface: var(--cd-light-surface);
  --cd-on-surface: var(--cd-light-on-surface);
  /* ... */
}

:root:has(#theme-night:checked) {
  color-scheme: dark;
  --cd-surface: var(--cd-dark-surface);
  --cd-on-surface: var(--cd-dark-on-surface);
  /* ... */
}
```

Switching between `Auto`, `Day`, and `Night` updates all surfaces, hairline borders, and form controls synchronously with zero JavaScript, zero cookies, and zero `localStorage`.

## Layer 3: Preserving the choice across form submissions

On pages with forms (`POST /ask` on Home, `POST /resolve` on follow-up pickers), each footer theme radio carries `form="ask-form"` or `form="resolve-form"`. Submitting the question sends the visitor's active `theme` value in the form body so the Worker renders the matching checked radio on the response page.

## Contrast verification in unit tests

Choosing soft cool off-white ink (`#DDE2F3`) rather than stark `#FFFFFF` on midnight navy (`#0D131F` / `#080E1A`) avoids fuzzy text glow at night while keeping primary copy above 12:1 contrast. `packages/civicdesk_model/test/model_test.dart` mathematically verifies every Editorial Light and Dark text-on-surface pair with the WCAG 2.x relative luminance formula.

See [Design system](../docs/design-system.md) and [ADR-0004](../docs/decisions/0004-zero-js-auto-night-mode.md).
