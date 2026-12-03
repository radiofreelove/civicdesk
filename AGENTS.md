# Agent Guidelines for CivicDesk (`radiofreelove/civicdesk`)

Rules for human and automated contributors working on the clean-slate CivicDesk repository.

## 1. Foundational Architecture (Searchlight Institute Blueprint)

- All rules, facts, concepts, bridges, and tests live in `registry/` as validated YAML backed by JSON Schema 2020-12 (`registry/schemas/`).
- **Never hardcode legal logic in UI templates or client scripts.** Every eligibility/routing decision must execute via the shared pure Dart JSON Logic engine (`packages/civicdesk_core/lib/src/engine/`) and pass executable scenario fixtures in `registry/tests/`.
- Every criterion must cite a dated primary `.gov` or court URL, declare `authority_layer`, declare `decision_mode` (`rule_bound`, `judgment_bound`, `in_court`, or `local_varies`), and distinguish `legally_sufficient` proof from `common_oververification`.
- Preserve `extends:` layer-cake inheritance, `effective_from`/`effective_to` temporal validity, and typed jurisdiction metadata (`JurisdictionConfig` in `packages/civicdesk_core/`).

## 2. Hosting, Privacy & Zero-Cost Constraints

- **100% Cloudflare Workers Static Assets only (`wrangler.jsonc`, `assets.directory: "./dist"`).** Do not add paid compute routes, databases, cookies, `localStorage`/`sessionStorage` writes, analytics, third-party CDNs, or live runtime LLM calls.
- Preserve `Referrer-Policy: no-referrer`, strict `Content-Security-Policy: default-src 'self'; script-src 'self'; style-src 'self'`, and zero-PII client-side execution.
- Keep `apps/civicdesk_web` in pure static Jaspr pre-rendering mode (`main.server.dart`, zero `@client` hydration islands, zero inline `<style>` or `<script>`) compiled by `packages/civicdesk_compiler`.
- Keep `apps/civicdesk_app` (Flutter 3.50, `package:material_ui`, `go_router`) as a standalone Flutter package outside the root pure-Dart `pubspec.yaml` workspace (consuming `packages/civicdesk_core` via relative path and `assets/registry_bundle.json` offline) so Cloudflare Workers Builds stays pure-Dart with zero Flutter SDK dependency.
- Offline watchers (`src/watchers/`) run strictly on scheduled GitHub Actions using free-tier APIs (OLRC/eCFR/Federal Register, LegiScan API, CourtListener REST API v4.7) and never block live users.

## 3. Radical Simplicity, Visual-First & Accessibility Hard Floors

- Maintain the 3-layer visual surface: Layer 0 (1 decision per screen, ≤60 visible words), Layer 1 (1-Card Action Pass, ≤150 visible words), and Layer 2 (collapsed native `<details>` Legal Proof Drawer).
- Never add stock photos, clip art, or AI-generated images. Use only the uniform `24×24`, `2px`-stroke `currentColor` inline SVG icon set (`packages/civicdesk_core/lib/src/assets/icons.dart`), always paired with a 2–4 word visible text label (`aria-hidden="true"` on decorative SVGs).
- Enforce WCAG 2.2 AA + targeted AAA in both Light and Dark themes: ≥7:1 text contrast, ≥4.5:1 non-text contrast, ≥44×44 px touch targets (≥48×48 dp in Flutter), 320px/400% zoom reflow, 0% focus occlusion, full no-JavaScript baseline, `forced-colors` / OS High Contrast precedence, crisp black-on-white `@media print` lock (with `#FFFFFF` QR quiet zone), RAM-only theme selection (defaulting to OS `prefers-color-scheme` with opt-in offline NOAA `Solar Auto`), and ≤50 KB page transfer on web.
- Scope the calm `Exit this page` control (`https://www.weather.gov` + triple-`Shift` + top skip link) **strictly** to workflows with `safety_sensitive: true`. Never display it on neutral front-door or general benefit pages.

## 4. Branch Protection & Mandatory Pre-PR Verification

- Never push directly to `main` once branch protection is enabled; use `feature/*` or `radar/*` branches and Pull Requests.
- Run `npx tsc --noEmit && npm run check` AND `(cd apps/civicdesk_app && flutter analyze --fatal-infos && flutter test)` before opening any PR. When editing `registry/`, refresh the Flutter offline bundle with `dart run packages/civicdesk_compiler/bin/build.dart --sync-app-bundle`.
