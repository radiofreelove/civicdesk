# Design system

CivicDesk uses the tactile Alpine Wayfinding design tokens exported from Google Stitch and stored as code in `packages/civicdesk_model/lib/src/palette.dart`.

## Palettes and WCAG contrast math

Every text-on-surface and button-label pair is verified by `packages/civicdesk_model/test/model_test.dart` using the WCAG 2.x relative luminance formula. Primary text hits `>= 7:1` (AAA); secondary text and interactive links hit `>= 4.5:1` (AA) across both Daylight and Night palettes.

| Token role | Daylight hex | Night hex | Contrast note |
| --- | --- | --- | --- |
| Sky canvas top | `#E7EFF8` | `#0B1322` | Cool mineral atmosphere behind the sheet |
| Elevated porcelain sheet | `#FFFFFF` | `#152238` | Physical depth via soft top highlight and ambient drop shadow |
| Recessed input well | `#EEF3FA` | `#0D1627` | Inset shadow distinguishes editable input and choice rows |
| Parked step surface | `#F3F7FC` | `#111C30` | Visually recedes below the boarding-pass perforation seam |
| Primary ink | `#0F1D35` | `#EDF3FC` | Soft cool off-white in Night mode avoids halation on dark screens |
| Secondary slate | `#41526E` | `#B0C1DA` | >= 6.9:1 on all card surfaces |
| Muted metadata | `#4A5C7A` | `#9AB0CF` | >= 6.0:1 on all card surfaces |
| Primary cobalt CTA | `#2557FF` to `#163FD6` | `#2D5BFF` to `#1B46E0` | `#FFFFFF` button text >= 4.7:1 |
| Sea-glass calm banner | `#E6F5EF` / `#0C563F` | `#0E2C24` / `#9CE0C8` | >= 8.0:1 reassurance strip |
| Amber barrier highlight | `#FDF3E1` / `#5C3B09` | `#2B2112` / `#F7DFB2` | >= 8.5:1 when Decision 2 auto-opens a drawer |
| Crisis red support | `#FDF0F2` / `#8E192D` | `#2D1419` / `#FCA5B3` | Reserved exclusively for safety screens |

## Typography and self-hosted fonts

- **Display and headings:** Plus Jakarta Sans (600, 700), self-hosted Latin WOFF2 (~24 KB combined).
- **Body and UI copy:** Open Sans (400, 600), self-hosted Latin WOFF2 (~38 KB combined).
- **Numeric clarity:** `font-variant-numeric: tabular-nums` on fees, wait times, phone numbers, and dates.
- **Zero external font fetches:** Font checksums and SIL OFL 1.1 attribution live in `site/web/fonts/fonts.json` and `THIRD_PARTY_NOTICES.md`.

## Core CSS auto night mode

1. `html { color-scheme: light dark; }` and `<meta name="color-scheme" content="light dark">` inform the browser before styles finish painting.
2. `@media (prefers-color-scheme: dark)` flips all `--cd-*` custom properties to the Night palette automatically with zero JavaScript and zero white flash.
3. Three header radio buttons (`Auto`, `Day`, `Night`) connect to `:root:has(#theme-day:checked)` and `:root:has(#theme-night:checked)` so visitors with light sensitivity or dyslexia can toggle contrast without JavaScript or cookies.
4. When a visitor submits `/ask` or `/resolve`, `form="ask-form"` / `form="resolve-form"` carries their `theme` choice to the server-rendered response page.
