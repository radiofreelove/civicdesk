# Agent Guidelines for CivicDesk (`radiofreelove/civicdesk`)

Rules for human and automated contributors working on the clean-slate CivicDesk repository.

## 1. Foundational Architecture (Searchlight Institute Blueprint)

- All rules, facts, concepts, bridges, and tests live in `registry/` as validated YAML backed by JSON Schema 2020-12 (`registry/schemas/`).
- **Never hardcode legal logic in UI templates or client scripts.** Every eligibility/routing decision must execute via the shared JSON Logic engine (`src/engine/`) and pass executable scenario fixtures in `registry/tests/`.
- Every criterion must cite a dated primary `.gov` or court URL, declare `authority_layer`, declare `decision_mode` (`rule_bound`, `judgment_bound`, `in_court`, or `local_varies`), and distinguish `legally_sufficient` proof from `common_oververification`.
- Preserve `extends:` layer-cake inheritance and `effective_from`/`effective_to` temporal validity.

## 2. Hosting, Privacy & Zero-Cost Constraints

- **100% Cloudflare Workers Static Assets only (`wrangler.jsonc`, `assets.directory: "./dist"`).** Do not add paid compute routes, databases, cookies, analytics, third-party CDNs, or live runtime LLM calls.
- Preserve `Referrer-Policy: no-referrer`, strict `Content-Security-Policy: default-src 'self'`, and zero-PII client-side execution.
- Offline watchers (`src/watchers/`) run strictly on scheduled GitHub Actions using free-tier APIs (OLRC/eCFR/Federal Register, LegiScan API, CourtListener REST API v4.7) and never block live users.

## 3. Radical Simplicity, Visual-First & Accessibility Hard Floors

- Maintain the 3-layer visual surface: Layer 0 (1 decision per screen, ≤60 visible words), Layer 1 (1-Card Action Pass, ≤150 visible words), and Layer 2 (collapsed native `<details>` Legal Proof Drawer).
- Never add stock photos, clip art, or AI-generated images. Use only the uniform `24×24`, `2px`-stroke `currentColor` inline SVG icon set (`src/ui/icons.ts`), always paired with a 2–4 word visible text label (`aria-hidden="true"` on decorative SVGs).
- Enforce WCAG 2.2 AA + targeted AAA: ≥7:1 text contrast, ≥4.5:1 non-text contrast, ≥44×44 px touch targets, 320px/400% zoom reflow, 0% focus occlusion, full no-JavaScript baseline, and ≤50 KB page transfer.
- Scope the calm `Exit this page` control (`https://www.weather.gov` + triple-`Shift` + top skip link) **strictly** to workflows with `safety_sensitive: true`. Never display it on neutral front-door or general benefit pages.

## 4. Branch Protection & Mandatory Pre-PR Verification

- Never push directly to `main` once branch protection is enabled; use `feature/*` or `radar/*` branches and Pull Requests.
- Run `npm run check` before opening any PR (executes `build`, `test:rules`, `test:html`, `test:simplicity`, and `test:a11y`).
