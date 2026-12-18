# Accessibility

CivicDesk treats accessibility as core architecture rather than post-hoc polish, drawing directly on the UK Home Office Accessibility Posters.

## Built-in accessibility guarantees

- **Screen readers and keyboard:** Semantic HTML5 landmarks (`header`, `main#main-content`, `footer`, `nav`), skip-to-main-content link, one `<h1>` per page, non-heading `<summary>` elements with `aria-hidden="true"` inline SVGs, explicit `<label for="...">` and `aria-describedby` associations, and un-preselected `fieldset`/`legend` radio groups.
- **Low vision & high contrast:** Linear editorial column (`max-width: 760px`), minimum `44px`/`48px` interactive targets, `@media (forced-colors: active)` border fallbacks, and WCAG 2.2 AA/AAA verified Editorial Light and Dark palettes.
- **Dyslexia and cognitive fatigue:** Left-aligned prose only, no italics, no underlined body text, no `ALL CAPS` words, Gelasio + Lato + tabular Red Hat Mono readability, typo-tolerant fallback matching in `civicdesk_match`, and the "One step today / Parked for later" split.
- **Deaf and hard-of-hearing visitors:** Voice hotlines always appear alongside non-voice options (`sms`, `tty`, `webchat`, `web`, `email`, or `online_filing`), rendered as tappable `tel:`, `sms:`, `mailto:`, and `https://` links.
- **Motion sensitivity:** `@media (prefers-reduced-motion: reduce)` collapses all transitions to near-zero duration.
- **No timeouts:** Nothing on CivicDesk expires or auto-advances while a visitor reads or types.
- **Safety transparency:** Safety pages put `tel:911` first and state clearly that `"Leave this site fast"` redirects to `weather.gov` without clearing browser history.

## Automated checks in CI

Every pull request verifies:

1. `CivicPalette` WCAG luminance contrast unit tests (`packages/civicdesk_model`).
2. `CopyRules` 9-rule validation across all JSON route cards (`packages/civicdesk_rules`).
3. `site/test/site_test.dart` parsing every generated HTML page to assert `lang="en"`, single `<h1>`, `main#main-content`, zero `<script` tags, and zero italics/underlines/centered prose.
