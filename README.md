# CivicDesk

Machine-readable government rules, executable conformance tests, and ultra-simple visual action passes—built from scratch on the [Searchlight Institute blueprint](https://www.searchlightinstitute.org/research/integrated-benefits-our-vision-for-america-gov/) for [civicdesk.net](https://civicdesk.net).

> CivicDesk is an independent public-interest project. It is **not** run or endorsed by any government agency or court and does **not** provide legal advice. Read [CHARTER.md](./CHARTER.md) for the transparent background of this clean-slate rebuild.

## Architecture: 4 Registries, 1 Engine, 2 Static Surfaces

- **Git-Versioned YAML Registries (`registry/`):**
  - `registry/rules/` — Layered criteria (`extends:` + `replaces:` federal → state), workflow and criterion `effective_from` / `effective_to` dates, `source_retrieved` timestamps, `rule_bound` / `judgment_bound` / `in_court` / `local_varies` discretion bounds, structured `proof_required` / `proof_any_of` chips, `common_oververification` vs. `rule_guardrail`, conditional `show_if` triage questions, and JSON Logic `when` expressions.
  - `registry/facts/` — Zero-PII Authoritative Fact Catalog (owning agency, verification mechanism, permanent vs. point-in-time volatility, and error-correction paths).
  - `registry/concepts/` — Cross-program reconciliation maps comparing how programs define shared concepts (`income` and `household`).
  - `registry/tests/` — Executable resident scenario conformance suites asserting matched criteria, clocks, proofs, fees, per-step authority modes, temporal cutovers, and negative `must_not_unlock_bridge_ids` cases.
  - `registry/bridges/` — Directed Rung 5 (proof reuse) and Rung 6 (automatic agency data match) legal bridge graph with plain-language preconditions and official application links.
- **1 Shared Pure Dart 3.14 Core Engine (`packages/civicdesk_core/`):** Zero-I/O, zero-DOM shared domain package powering JSON Logic rule evaluation, `extends:` / `replaces:` inheritance, temporal validity (defaulting `--as-of` to the current UTC date), typed `JurisdictionConfig`, split `OregonStatutoryCalendar` (ORS 187.010 + ORS 174.120 Friday-after-Thanksgiving variance) vs. `FederalPostalCalendar`, offline NOAA `SolarScheduleCalculator`, WCAG 2.2 AAA light/dark design tokens, inline SVG icons, ISO/IEC 18004 QR generation, and the compiled `CivicRegistryBundle`.
- **Pure Static Jaspr SSG + Dart Compiler (`apps/civicdesk_web/` + `packages/civicdesk_compiler/`):** Validates `registry/` against JSON Schema 2020-12, gates builds on all 34+ executable conformance tests, emits pure static HTML via Jaspr (`main.server.dart` only, zero `@client` hydration islands, zero inline `<style>`/`<script>`), emits a typed structural WCAG 2.2 AAA Light/Dark stylesheet + compact strict-CSP progressive JS bundle, and builds `/v1/*.json` (including `/v1/bundle.json`), `/llms.txt`, `_headers`, `_redirects`, and favicons into `dist/`.
- **Offline-First Flutter 3.50 Native Client (`apps/civicdesk_app/`):** Cross-platform Android/iOS/Linux/macOS/Windows app built on standalone `package:material_ui`, `go_router`, and `packages/civicdesk_core` consuming the bundled offline `assets/registry_bundle.json` (verified in sync with `registry/` by CI) with identical WCAG 2.2 AAA Light/Dark + OS High Contrast themes, RAM-only OS System / offline NOAA `Solar Auto` (with `AppLifecycleState.resumed` wake recheck), split Oregon/Federal deadline calculator, white-quiet-zone QR code, and strictly scoped Quick Exit.
- **2 Pure Static Web Outputs (`dist/` on Cloudflare Workers Static Assets — `$0` unlimited):**
  1. **Visual-First Human Web App:** 1 decision per screen (≤60 words), 1-Card Action Passes (≤150 words), collapsed `<details>` legal proof drawers, **100% functional without JavaScript** (including pre-rendered `/bridges/<proof>/` filter routes and `<details>` safety branches), zero-FOUC WCAG 2.2 AAA dark mode defaulting to OS `prefers-color-scheme` with a RAM-only header selector (`System`, offline NOAA `Solar Auto`, `Light`, `Dark` — zero cookies, zero `localStorage`/`sessionStorage`), plus progressive client-side RFC 5545 `.ics` deadline exports and printable black-on-white Statutory Cover Slips.
  2. **Open Static Rule & Conformance API:** `/v1/index.json`, `/v1/bundle.json`, `/v1/inputs.json`, `/v1/schemas/*.json`, `/v1/facts.json`, `/v1/concepts.json`, `/v1/bridges.json`, `/v1/rules/*.json`, `/v1/conformance.json`, `/v1/conformance/*.json`, and `/llms.txt`.

## Initial Vertical Slice (Oregon Pilot + Federal Floor)

- **Benefits (`/or/benefits/`):** Oregon Health Plan (OHP/Medicaid electronic-first renewal, 19–64 community-engagement exemptions, and dual 10-day continued-coverage / 90-day fair-hearing clocks under `OAR 410-200-0145` & `42 C.F.R. §§ 431.230–.231`), SNAP, WIC mandatory income skip (`7 C.F.R. § 246.7(d)(2)(vi)`), and HUD HOTMA Safe Harbor (`24 C.F.R. § 5.609(c)(3)`).
- **Housing Court (`/or/renters/`):** Streamlined around the Oregon Supreme Court and OSB Licensed Paralegal (LP) crisis priorities (`RLP 1.1(m)` / `11.2`): termination notice defenses (`ORS 90.394` 10/13-day + `ORS 90.155(2)` 3-day mail + `ORS 105.136` notice & `ORS 90.395(3)` rent-aid dismissal), FED Court Summons & First Appearance (`ORS 105.135`, same-day `ORS 105.137(8)` Answer, `$88` `ORS 105.130(3)` fee + `ORS 21.682` waiver, and `2025 c.598` SB 690 infant OHP HRSN 90–104 day trial reschedule), 4-day Notice of Restitution / stipulation noncompliance hearings (`ORS 105.146–105.159`), `$0` eviction record sealing (`ORS 105.163` / `105.164`), rent stabilization (`9.5%` 2026 / `10.0%` 2027 / `6.0%` >30-space parks under `2025 c.387`), and 31-day security deposit small-claims recovery (`ORS 90.300`).
- **Family Court (`/or/family/`):** Aligned with Oregon Supreme Court LP scope (`RLP 1.1(l)` / `11.1`) and free county Family Law Facilitators (`ORS 3.428`): 30-day civil Response & Notice of Intent to Appear (`ORCP 7 C(2)`, `ORCP 69 B(2)`, `UTCR 8.010`), divorce/unmarried custody gates (`ORS 107.075`, `ORS 107.093`, 2025 Uniform Parentage Act `ORS 109.065`, `ORS 109.741`, `ORS 3.425(6)(b)` indigent parenting-class access, `ORS 107.755` DV mediation opt-out), `$0`-upfront Oregon DOJ Child Support (`OAR 137-055-1080`, 30-day hearing clock `ORS 25.511`, 2026 `$1,729/mo` self-support reserve `OAR 137-050-0745`, `ORS 25.245` TANF/SSI `$0` presumption), and post-judgment modifications (`$167`) / 45-day expedited parenting-time enforcement (`$56`, `ORS 107.434`) / remedial contempt (`$56`, `ORS 33.055`).
- **Lease & Safety (`/or/safety-options/`, `safety_sensitive: true`):** Single neutral-URL, no-history route with strictly scoped Quick Exit combining `$0` 2-year FAPA restraining orders (`ORS 107.710–107.725`, `2023 c.140`, explicit `RLP 11.1(b)(13)` LP exclusion guardrail), `ORS 90.453(4)(b)` 14-day `$0`-break-fee lease exit (including bias crime `2023 c.549`), and `ORS 90.459(2)` prompt lock changes.
- **Name & ID (`/or/id-records/`, `safety_sensitive: true`):** Multi-task Oregon name & sex-marker roadmap (Circuit Court petition `ORS 33.410 / 33.460` + `ORS 21.682` fee waiver/deferral request → Social Security `Form SS-5` → Oregon DMV `OAR 735-062-0014 / 0013` → optional Passport & birth record updates).

## Local Build & Full Verification (Dart 3.14 + Flutter 3.50 + Node 22)

```bash
dart pub get
npm install
npx playwright install chromium
npx tsc --noEmit
npm run check

# Flutter 3.50 native client (standalone package consuming packages/civicdesk_core)
(cd apps/civicdesk_app && flutter pub get && flutter analyze --fatal-infos && flutter test)
```

Individual gates:
- `npm run build` — runs `scripts/build.mjs` → `packages/civicdesk_compiler/bin/build.dart` (auto-bootstrapping SHA-256-verified Dart 3.14.0 on build runners without Dart) to validate JSON Schemas, enforce Question Protocol & oververification linters, execute all 34+ conformance scenarios, and compile static Jaspr HTML + content-hashed CSS/JS + `/v1/*.json` + `/llms.txt` to `dist/`. Pass `--sync-app-bundle` after editing `registry/` to refresh `apps/civicdesk_app/assets/registry_bundle.json`.
- `npm run test:rules` — runs `dart analyze --fatal-infos` and `dart test` across `packages/civicdesk_core`, `packages/civicdesk_compiler`, and `apps/civicdesk_web` (including offline Flutter bundle sync verification).
- `npm run test:html` — runs `html-validate` across every generated HTML page.
- `npm run test:simplicity` — enforces visible word-count caps (Layer 0 ≤60, Layer 1 ≤150 including safety branches, question headings ≤12, choice titles ≤4, step labels ≤15), no double negatives, no icon-only controls, Quick Exit scoping, and ≤50 KB wire transfer size.
- `npm run test:a11y` — runs Playwright + `@axe-core/playwright` across 100% of generated routes (WCAG 2.2 AA + AAA 7:1 contrast in Light and Dark modes, RAM-only ThemeSwitcher & offline NOAA Solar Auto, 320px/400% & 360px 200% zoom reflow, text spacing, `forced-colors` border-style preservation, black-on-white print lock & `#FFFFFF` QR quiet zone, Quick Exit `ev.repeat` & blanking behavior, keyboard-only zero-occlusion navigation, full no-JS E2E including `/bridges/`, security headers, and zero cookies/storage/third-party requests).
- `apps/civicdesk_app` (`flutter analyze --fatal-infos && flutter test`) — verifies Solar Auto sunrise/sunset + `AppLifecycleState.resumed` wake recheck, E2E renter/safety/bridge flows, split ORS 174.120 / USPS calendars, white QR quiet zone in Dark mode, 320dp + 200% text scaling reflow, and Flutter `Semantics` tap-target, label, and contrast guidelines in Light and Dark themes.

## Automated Source Watchers (Offline GitHub Actions — `$0`)

`npm run watch:sources` checks registry citations and staleness twice weekly on GitHub Actions without touching live user traffic:
1. **Citation Hash & Staleness Sweep:** Hashes primary federal (`ecfr.gov`, `uscode.house.gov`, `federalregister.gov`) and Oregon (`oregonlegislature.gov`, `secure.sos.state.or.us`, `oregon.gov`) URLs cited in `registry/`, flags `source_retrieved` dates older than 90 days, and opens/updates a `policy-radar` issue when drift is detected.
2. **Federal & State Bills:** LegiScan API (optional `LEGISCAN_API_KEY` secret — free public tier).
3. **Active Litigation:** CourtListener REST API v4.7 (optional `COURTLISTENER_API_TOKEN` secret — free tier).

## Licensing

- **Code, engine, compiler, and scripts:** [MIT License](./LICENSE)
- **Rule registries, schemas, conformance tests, and UI copy:** [CC BY 4.0](./LICENSE-CONTENT.md)
