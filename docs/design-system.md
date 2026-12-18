# Design system

CivicDesk uses the **CivicDesk Editorial System** design tokens exported from Google Stitch (`civicdesk_design_system.md`) and enforced in code inside `packages/civicdesk_model/lib/src/palette.dart` and `site/web/styles.css`.

## Editorial minimalism principles

- **Cool porcelain grounds and deep civic navy:** High legibility for red-green colorblindness (deuteranopia and protanopia), avoiding warm olive, brown, or terracotta accents.
- **Tonal layering and `1px` hairlines:** Interactive panels sit on clean flat layers with `1px` hairline borders and crisp `4px` / `6px` radii. Drop shadows, decorative gradients, and pill buttons are omitted.
- **Editorial column layout:** A centered `760px` column focuses the visitor on one step at a time inside a `960px` header and footer frame, scaling down to `16px` gutters on narrow screens.

## Palettes and WCAG contrast math

Every text-on-surface and button-label pair is verified by `packages/civicdesk_model/test/model_test.dart` using the WCAG 2.x relative luminance formula. Primary text hits `>= 7:1` (AAA); secondary copy, outlines, and error banners hit `>= 4.5:1` (AA) across both Light and Dark palettes.

| Token role | Light hex | Dark hex | Contrast note |
| --- | --- | --- | --- |
| Primary action & active links | `#002550` (on `#FFFFFF`) | `#A9C7FF` (on `#013062`) | Deep civic navy in Daylight; soft cool blue in Night |
| Primary hover fill | `#143B6E` (on `#FFFFFF`) | `#90B5FC` (on `#013062`) | Keeps >= 6.9:1 text contrast on Night hover states |
| Surface ground | `#F9F9FF` | `#0D131F` | Cool porcelain white / deep midnight slate |
| Lowest container (inputs, panels) | `#FFFFFF` | `#080E1A` | Recessed or bordered editorial surfaces |
| Low container (footer bar, calm banners) | `#F1F3FF` | `#161C28` | Subtle tonal separation from page ground |
| Container (active switcher pill) | `#E8EEFF` | `#1A202C` | Clear active selection inside footer control |
| Primary ink (`on-surface`) | `#161C28` | `#DDE2F3` | Avoids pure black/white glare while staying AAA |
| Secondary ink (`on-surface-variant`) | `#43474F` | `#C3C6D1` | >= 8.2:1 on page and panel surfaces |
| Interactive border (`outline`) | `#747780` | `#8D909A` | >= 4.5:1 input field and radio boundaries |
| Hairline divider (`outline-variant`) | `#C3C6D1` | `#43474F` | Crisp `1px` directory rows and header/footer rules |
| Urgent safety / error banner | `#FFDAD6` / `#93000A` | `#93000A` / `#FFDAD6` | >= 7.1:1 urgency contrast reserved for alerts and 911/safety gates |

## Typography and self-hosted fonts

- **Display and section headings:** Gelasio (weights 500, 600), self-hosted Latin WOFF2 (~40 KB combined).
- **Body copy, labels, and controls:** Lato (weights 400, 700), self-hosted Latin WOFF2 (~46 KB combined).
- **Monetary figures, wait times, and metadata:** Red Hat Mono (weight 500), self-hosted Latin WOFF2 (~10 KB) with `font-variant-numeric: tabular-nums`.
- **Zero external font fetches:** Font SHA-256 digests and SIL OFL 1.1 attribution live in `site/web/fonts/fonts.json` and `THIRD_PARTY_NOTICES.md`.

## Core CSS auto night mode

1. `:root { color-scheme: light dark; }` and `<meta name="color-scheme" content="light dark">` inform the browser before styles finish painting.
2. `@media (prefers-color-scheme: dark)` and `light-dark(...)` flip all `--cd-*` custom properties to the Dark palette automatically with zero JavaScript and zero white flash.
3. A quiet segmented switcher in `.site-footer` (`Auto`, `Day`, `Night`) uses native radio inputs matched by `:root:has(#theme-day:checked)` and `:root:has(#theme-night:checked)` so visitors with light sensitivity or dyslexia can override contrast without JavaScript or cookies.
4. When a visitor submits `/ask` or `/resolve`, `form="ask-form"` / `form="resolve-form"` carries their `theme` choice to the server-rendered response page.
