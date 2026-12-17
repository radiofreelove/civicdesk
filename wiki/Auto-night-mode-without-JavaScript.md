# Auto Night Mode Without JavaScript

Most dark-mode toggles inject a small `<script>` tag into `<head>` to avoid a bright white flash while `localStorage` loads. Because CivicDesk ships `Content-Security-Policy: script-src 'none'`, it solves auto night mode and manual overrides purely in HTML5 and CSS.

## Layer 1: Browser and OS automatic night mode

Every page starts with two declarations before the first paint:

1. `<meta name="color-scheme" content="light dark">` in `<head>`.
2. `html { color-scheme: light dark; }` plus `@media (prefers-color-scheme: dark)` in [styles.css](../site/web/styles.css).

When the operating system or browser prefers dark appearance, the browser initializes a dark canvas and switches every `--cd-*` custom property (`--cd-sky-top: #0B1322`, `--cd-porcelain: #152238`, `--cd-ink: #EDF3FC`) before rendering a single pixel.

## Layer 2: Manual `Auto / Day / Night` switch for light sensitivity

Some dyslexic readers find dark backgrounds create halation and always want daylight contrast, even if their laptop is in dark mode. Other visitors in quiet or dark rooms want night colors immediately.

The header places three standard radio inputs (`#theme-auto`, `#theme-day`, `#theme-night`) inside a `fieldset`/`legend` control, styled purely via CSS `:has()`:

```css
:root:has(#theme-day:checked) {
  color-scheme: light;
  --cd-porcelain: #FFFFFF;
  --cd-ink: #0F1D35;
  /* ... */
}

:root:has(#theme-night:checked) {
  color-scheme: dark;
  --cd-porcelain: #152238;
  --cd-ink: #EDF3FC;
  /* ... */
}
```

Switching between `Auto`, `Day`, and `Night` updates all surfaces, shadows, borders, and form controls synchronously with zero JavaScript, zero cookies, and zero `localStorage`.

## Layer 3: Preserving the choice across form submissions

On pages with forms (`POST /ask` on Home, `POST /resolve` on tiebreakers), each theme radio carries `form="ask-form"` or `form="resolve-form"`. Submitting the question automatically sends the visitor's active `theme` value in the form body so the Worker renders the matching checked radio on the Route Pass response.

## Contrast verification in unit tests

Choosing soft off-white ink (`#EDF3FC`) rather than pure `#FFFFFF` on deep navy (`#152238`) avoids fuzzy text glow at night while keeping primary copy above 12:1 contrast. `packages/civicdesk_model/test/model_test.dart` mathematically verifies every Daylight and Night text-on-surface pair with the WCAG 2.x relative luminance formula.

See [Design system](../docs/design-system.md) and [ADR-0004](../docs/decisions/0004-zero-js-auto-night-mode.md).
