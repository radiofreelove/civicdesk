# CivicDesk

Machine-readable government rules, executable conformance tests, and ultra-simple visual action passes—built from scratch on the [Searchlight Institute blueprint](https://www.searchlightinstitute.org/research/integrated-benefits-our-vision-for-america-gov/) for [civicdesk.net](https://civicdesk.net).

> CivicDesk is an independent public-interest project maintained by **the Editor** (`editor@civicdesk.net`). It is **not** run or endorsed by any government agency or court and does **not** provide legal advice. Read [CHARTER.md](./CHARTER.md) for the transparent background of this clean-slate rebuild.

## Architecture: 4 Registries, 1 Engine, 2 Static Surfaces

- **Git-Versioned YAML Registries (`registry/`):**
  - `registry/rules/` — Layered criteria (`extends:` + `replaces:` federal → state), workflow and criterion `effective_from` / `effective_to` dates, `source_retrieved` timestamps, `rule_bound` / `judgment_bound` / `in_court` / `local_varies` discretion bounds, structured `proof_required` / `proof_any_of` chips, `common_oververification` vs. `rule_guardrail`, conditional `show_if` triage questions, and JSON Logic `when` expressions.
  - `registry/facts/` — Zero-PII Authoritative Fact Catalog (`14` facts detailing owning agency, verification mechanism, permanent vs. point-in-time volatility, and error-correction paths).
  - `registry/concepts/` — Cross-program reconciliation maps comparing how programs define shared concepts (`income` and `household`).
  - `registry/tests/` — Executable resident scenario conformance suites (`138` cases across `15` workflow suites) asserting matched criteria, clocks, proofs, fees, per-step authority modes, temporal cutovers, and negative `must_not_unlock_bridge_ids` cases.
  - `registry/bridges/` — Directed Rung 5 (proof reuse) and Rung 6 (automatic agency data match) legal bridge graph (`15` unique bridges: `10` in OR, `9` in WA, `8` in UT; `8` proof views) with plain-language preconditions and official application links.
  - `registry/forms/` & `registry/drift/` — `9` declarative minimal-disclosure forms and `4` verified counter/litigation drift log entries.
- **1 Shared Pure Dart 3.14 Core Engine (`packages/civicdesk_core/`):** Zero-I/O, zero-DOM shared domain package powering JSON Logic rule evaluation, `extends:` / `replaces:` inheritance, civil PT/MT `--as-of` temporal evaluation (`JurisdictionConfig.civilTime`: `America/Los_Angeles` PT for Oregon and Washington, `America/Denver` MT for Utah, preventing UTC off-by-one drift), typed `JurisdictionConfig`, split `OregonStatutoryCalendar` (`ORS 187.010` + `ORS 174.120` Friday-after-Thanksgiving variance), `UtahStatutoryCalendar` (Pioneer Day `July 24`), and `FederalPostalCalendar`, offline NOAA `SolarScheduleCalculator`, WCAG 2.2 AAA light/dark design tokens, inline SVG icons, ISO/IEC 18004 QR generation, and the compiled `CivicRegistryBundle`.
- **Pure Static Jaspr SSG + Dart Compiler (`apps/civicdesk_web/` + `packages/civicdesk_compiler/`):** Validates `registry/` against JSON Schema 2020-12, gates builds on all `138` executable conformance tests, emits pure static HTML via Jaspr (`main.server.dart` only, zero `@client` hydration islands, zero inline `<style>`/`<script>`), emits a typed structural WCAG 2.2 AAA Light/Dark stylesheet + compact strict-CSP progressive JS bundle (plus `vault-packet` `.civicbundle` crypto module), and builds `/v1/*.json`, `/v1/attestations/`, `/llms.txt`, `_headers`, `_redirects`, and favicons into `dist/`.
- **Offline-First Flutter 3.50 Native Client (`apps/civicdesk_app/`):** Standalone cross-platform Android/iOS/Linux/macOS/Windows app built on `package:material_ui`, `go_router`, and `packages/civicdesk_core` consuming the bundled offline `assets/registry_bundle.json` (verified in sync with `registry/` by CI) with identical WCAG 2.2 AAA Light/Dark + OS High Contrast themes, RAM-only OS System / offline NOAA `Solar Auto` (with `AppLifecycleState.resumed` wake recheck), Oregon/Utah/Federal statutory deadline calculators, encrypted `.civicbundle` packet export/import, white-quiet-zone QR code, and strictly scoped Quick Exit.
- **2 Pure Static Web Outputs (`dist/` on Cloudflare Workers Static Assets — `$0` unlimited):**
  1. **Visual-First Human Web App:** 1 decision per screen (≤60 words), 1-Card Action Passes (≤150 words), collapsed `<details>` legal proof drawers, **100% functional without JavaScript** (including pre-rendered `/<state>/bridges/<proof>/` filter routes and `<details>` safety branches), zero-FOUC WCAG 2.2 AAA dark mode defaulting to OS `prefers-color-scheme` with a RAM-only header selector (`System`, offline NOAA `Solar Auto`, `Light`, `Dark` — zero cookies, zero `localStorage`/`sessionStorage`), plus progressive client-side RFC 5545 `.ics` deadline exports and bilingual English/Spanish printable black-on-white Statutory Cover Slips.
  2. **Open Static Rule & Conformance API:** `/v1/index.json`, `/v1/bundle.json`, `/v1/inputs.json`, `/v1/schemas/*.json`, `/v1/facts.json`, `/v1/concepts.json`, `/v1/bridges.json`, `/v1/forms.json`, `/v1/drift.json`, `/v1/rules/*.json`, `/v1/conformance.json`, `/v1/conformance/*.json`, `/v1/attestations/index.json` (Horizon 2 static Open Benefit Attestation Profile), and `/llms.txt`.

## Live 3-State Scope (Oregon, Washington & Utah — 15 Workflows)

- **State Front Door (`/`), Reference & Recovery (`/open/`, `/about/`, `/about/rebuild/`, `/404.html`):** Neutral `<35`-word front door routing to `/or/`, `/wa/`, and `/ut/`, machine-readable registry browser, public rebuild transparency note & changelog, and multi-state 404 hub links.
- **Oregon (`/or/`, 5 workflows):**
  - **Benefits (`/or/benefits/`):** OHP/Medicaid electronic-first renewal, 19–64 community-engagement exemptions, and dual 10-day/90-day appeal clocks (`OAR 410-200-0145`, `42 C.F.R. §§ 431.230–.231`), SNAP + 7-day Expedited SNAP & 29-county ABAWD exemptions, WIC (`7 C.F.R. § 246.7(d)(2)(vi)`), and HUD HOTMA Safe Harbor (`24 C.F.R. § 5.609(c)(3)`).
  - **Housing Court (`/or/renters/`):** Split eviction notices (`ORS 90.394` 10d/13d, 30d, 90d, 24h/lockout, `ORS 90.395(3)` rent-aid dismissal, `2026 SB 1523` & `HB 4123` protections), FED Summons & First Appearance (`ORS 105.135`, `$88` fee + `ORS 21.682` waiver, `2025 c.598` SB 690 infant OHP HRSN 90–104 day trial reschedule), Portland `10%+` relocation intersection, rent stabilization (`2025 c.387`), `$0` eviction record sealing (`ORS 105.163`/`105.164`), and 31-day security deposit recovery (`ORS 90.300`).
  - **Family Court (`/or/family/`):** 30-day civil Response (`ORCP 7 C(2)`), divorce/custody & `ORS 3.428` Family Law Facilitators, `$0`-upfront Oregon DOJ Child Support, and post-judgment/parenting-time enforcement.
  - **Lease & Safety (`/or/safety-options/`, `safety_sensitive: true`):** Neutral-URL, no-history route with strictly scoped Quick Exit covering `$0` FAPA/SAPO/Stalking/EPPDAPA protection orders, Oregon DOJ ACP, `ORS 90.453(4)(b)` 14-day `$0`-break-fee lease exit, and `ORS 90.459(2)` prompt lock changes.
  - **Name & ID (`/or/id-records/`, `safety_sensitive: true`):** Circuit Court petition (`ORS 33.410 / 33.460` + `ORS 21.682` fee waiver), Social Security `Form SS-5`, Oregon DMV (`Form OHA 2673` / `OAR 735-062-0014`), `$0` homeless ID/birth waivers, and Passport/birth records.
- **Washington (`/wa/`, 5 workflows):**
  - **Benefits (`/wa/benefits/`):** Apple Health (Medicaid), Basic Food (SNAP), WIC, and HUD HOTMA Safe Harbor.
  - **Housing Court (`/wa/renters/`):** Eviction notices, `RCW 59.18.640` Right to Counsel, `HB 1217` rent cap, `GR 34` fee waivers, and deposit recovery.
  - **Family Court (`/wa/family/`):** Parenting plans, `GR 34` fee waivers, and Division of Child Support.
  - **Lease & Safety (`/wa/safety-options/`, `safety_sensitive: true`):** `RCW 7.105` `$0` protection orders, Address Confidentiality Program, and survivor lease release & lock changes.
  - **Name & ID (`/wa/id-records/`, `safety_sensitive: true`):** Court name change (`GR 34` waiver), `Form SS-5`, Washington DOL gender-X/marker update, and DOH birth record updates.
- **Utah (`/ut/`, 5 workflows):**
  - **Benefits (`/ut/benefits/`):** Utah Medicaid / DWS programs, SNAP, WIC, and HUD HOTMA Safe Harbor.
  - **Housing Court (`/ut/renters/`):** 3-business-day unlawful detainer notices with the Utah Pioneer Day (`July 24`) statutory holiday calendar, fee waivers, and `§ 57-17-5` deposit notice.
  - **Family Court (`/ut/family/`):** Title 81 family law, court fee waivers, Office of Recovery Services child support, and parenting plans.
  - **Lease & Safety (`/ut/safety-options/`, `safety_sensitive: true`):** Protective orders, Safe at Home ACP, and survivor lease release & lock changes.
  - **Name & ID (`/ut/id-records/`, `safety_sensitive: true`):** District Court name & sex-marker petition with fee waiver, `Form SS-5`, Utah DLD updates, and Vital Records updates.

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
- `npm run build` — runs `scripts/build.mjs` → `packages/civicdesk_compiler/bin/build.dart` (auto-bootstrapping SHA-256-verified Dart 3.14.0 on build runners without Dart) to validate JSON Schemas, enforce Question Protocol & oververification linters, evaluate `--as-of` using each jurisdiction's civil PT/MT clock (overrideable via `dart run packages/civicdesk_compiler/bin/build.dart --as-of YYYY-MM-DD`), execute all `138` conformance scenarios, bundle client crypto assets, and compile static Jaspr HTML + content-hashed CSS/JS + `/v1/*.json` + `/llms.txt` to `dist/`. Pass `--sync-app-bundle` after editing `registry/` to refresh `apps/civicdesk_app/assets/registry_bundle.json`.
- `npm run test:rules` — runs `dart analyze --fatal-infos` and `dart test` across `packages/civicdesk_core`, `packages/civicdesk_compiler`, and `apps/civicdesk_web` (including offline Flutter bundle sync verification).
- `npm run test:client` — runs TypeScript unit tests for the client `.civicbundle` crypto & JSON Logic evaluator (`tests/client/vault_packet.test.ts`).
- `npm run test:html` — runs `html-validate` across every generated HTML page.
- `npm run test:simplicity` — enforces visible word-count caps (Layer 0 ≤60, Layer 1 ≤150 including safety branches, question headings ≤12, choice titles ≤4, step labels ≤15), no double negatives, no icon-only controls, Quick Exit & `no-store` scoping, and ≤50 KB wire transfer size.
- `npm run test:a11y` — runs Playwright + `@axe-core/playwright` across 100% of generated routes (WCAG 2.2 AA + AAA 7:1 contrast in Light and Dark modes, RAM-only ThemeSwitcher & offline NOAA Solar Auto, 320px/400% & 360px 200% zoom reflow, text spacing, `forced-colors` border-style preservation, black-on-white print lock & `#FFFFFF` QR quiet zone, Quick Exit `ev.repeat` & blanking behavior, keyboard-only zero-occlusion navigation, full no-JS E2E including `/<state>/bridges/`, security headers, and zero cookies/storage/third-party requests).
- `apps/civicdesk_app` (`flutter analyze --fatal-infos && flutter test`) — verifies Solar Auto sunrise/sunset + `AppLifecycleState.resumed` wake recheck, E2E renter/safety/bridge flows, split Oregon/Utah/Federal calendars, white QR quiet zone in Dark mode, 320dp + 200% text scaling reflow, and Flutter `Semantics` tap-target, label, and contrast guidelines in Light and Dark themes.

## Automated Source Watchers (Offline GitHub Actions — `$0`)

`.github/workflows/radar.yml` runs twice weekly (`cron: "0 14 * * 1,4"`, Mondays & Thursdays at 14:00 UTC) and on manual `workflow_dispatch` without touching live user traffic:
1. **Unit Checks & Three-Branch Radar:** Executes `npm run test:watchers` followed by `npm run watch:sources` (`src/watchers/run.ts`), hashing primary federal (`ecfr.gov`, `uscode.house.gov`, `federalregister.gov`, `medicaid.gov`) and Oregon/Washington/Utah primary URLs + form checksums (`252` citations across `110` unique URLs), flagging `source_retrieved` dates older than 90 days, plus optional free-tier **LegiScan API** (`LEGISCAN_API_KEY`) and **CourtListener REST API v4.7** (`COURTLISTENER_API_TOKEN`) checks.
2. **Artifacts & Drift Issues:** Uploads `watcher-report.json` and `.radar-report.md` (`radar-artifacts`). On scheduled runs when `drift_detected` is `true`, `radar.yml` automatically opens or comments on an open `policy-radar` GitHub issue using `.radar-report.md`.
3. **Temporal Cutovers:** `.github/workflows/scheduled-cutover.yml` runs monthly and on January 1 in `America/Los_Angeles` civil time to verify upcoming statutory cutovers and open `radar/scheduled-cutover-*` PRs when effective-date changes take effect.

## Steward & Rule Corrections

CivicDesk is maintained by **the Editor** (`editor@civicdesk.net`). To report a changed statute, fee, deadline, or agency paperwork mismatch, email [`editor@civicdesk.net`](mailto:editor@civicdesk.net) or [open a GitHub issue](https://github.com/radiofreelove/civicdesk/issues) — **never send personal, medical, or case details**.

## Licensing

- **Code, engine, compiler, and scripts:** [MIT License](./LICENSE)
- **Rule registries, schemas, conformance tests, and UI copy:** [CC BY 4.0](./LICENSE-CONTENT.md)
