# CivicDesk Phase 1 Remediation & Phase 2 Implementation Audit Manifest

- **Repository:** `radiofreelove/civicdesk` (`https://civicdesk.net`)
- **Branch:** `feature/phase-2-vault-prefill-watchers`
- **Build Stamp:** `as_of=2026-12-04` (`UTC`), `build_id=f08543ea`
- **Generated Counts:** 5 workflows, 10 Rung 5/6 bridges (8 proof views), 7 declarative forms, 4 drift log entries, 58 executable registry conformance scenarios, 50 routes indexed in `dist/v1/index.json` + `dist/404.html` (`51` HTML files in `dist/`).
- **Architecture Invariants:** 100% Cloudflare Workers Static Assets (`wrangler.jsonc` `assets.directory = "./dist"`, zero paid Worker scripts, zero KV/D1/databases, zero runtime LLM calls), pure Dart 3.14 domain/evaluation/PDF core (`packages/civicdesk_core/`), pure static Jaspr SSG (`apps/civicdesk_web/lib/main.server.dart` only, zero `@client`, zero inline `<style>` or `<script>`), offline Flutter 3.50 parity (`apps/civicdesk_app/` via `assets/registry_bundle.json`), zero cookies, zero `localStorage`, zero `sessionStorage`, zero `IndexedDB`, `Referrer-Policy: no-referrer`, and `Content-Security-Policy: default-src 'self'; script-src 'self'; style-src 'self'`.

---

## Owner Sign-Off Flag: Centralized Steward Contact (`BUG-03`)

- **Configured Value:** `JurisdictionRegistry.steward` -> `stewardName: 'Theia'`, `stewardEmail: 'rocicorp@muse.ai'` at [`packages/civicdesk_core/lib/src/models/jurisdiction.dart`](packages/civicdesk_core/lib/src/models/jurisdiction.dart#L42-L51) (lines `48-49`).
- **Scope Audit (`git grep -n "rocicorp@muse\.ai"`):** Zero other production code occurrences exist outside `JurisdictionRegistry.steward`; the remaining matches are test assertions in [`apps/civicdesk_web/test/components_test.dart`](apps/civicdesk_web/test/components_test.dart#L122-L125) and [`tests/a11y/site.spec.ts`](tests/a11y/site.spec.ts#L868-L902).
- **Action Required Before Merge:** Owner sign-off confirming `Theia <rocicorp@muse.ai>` remains the intended public steward address for `civicdesk.net`, `/about/`, and `mailto:` rule-error links.

---

## Workstream 0: Pre-Flight Audit Fixes & Statutory Currency Hardening

### Technical Audit Fixes (`BUG-01` through `BUG-04`)
- **`BUG-01` (`/v1/` & Legacy Redirects):** [`site-root/_redirects`](site-root/_redirects) serves `301` redirects for `/v1 -> /v1/index.json`, `/v1/ -> /v1/index.json`, `/start -> /`, `/medicaid/ -> /or/benefits/`, `/id-records/ -> /or/id-records/`, `/or/safety-lease -> /or/safety-options/`, and `/or/lease-options -> /or/safety-options/`. Verified in [`tests/a11y/serve.ts`](tests/a11y/serve.ts) and [`tests/a11y/site.spec.ts`](tests/a11y/site.spec.ts).
- **`BUG-02` (`404.html` Verification):** Compiled `dist/404.html` uses root-relative hashed CSS (`/assets/site.6a33b4dc.css`), passes `html-validate` and `tests/simplicity/lint.ts` (`41,660` B gzipped total wire), and is Playwright-verified with HTTP `404` and loaded stylesheet on both `/missing-page` and `/or/missing-page`.
- **`BUG-03` (Algedonic Issue Prefill & Safety Privacy):** `buildMismatchUrl` in [`apps/civicdesk_web/lib/src/components/web_helpers.dart`](apps/civicdesk_web/lib/src/components/web_helpers.dart) passes canonical `workflow_id` (or clean route slug) in both `title` and `workflow` query params matching `.github/ISSUE_TEMPLATE/rule-mismatch.yml`, and never appends client-side tab state or user input on `safety_sensitive: true` pages (`/or/id-records/`, `/or/safety-options/`).
- **`BUG-04` (UTC vs. Oregon Local Date Drift):** `parseIsoDateUtc` in [`packages/civicdesk_core/lib/src/engine/as_of.dart`](packages/civicdesk_core/lib/src/engine/as_of.dart) parses `YYYY-MM-DD` cleanly in UTC without local-timezone off-by-one shifts across year boundaries and leap years (tested in [`packages/civicdesk_core/test/calendar_test.dart`](packages/civicdesk_core/test/calendar_test.dart)); build stamp in [`packages/civicdesk_compiler/lib/src/site_builder.dart`](packages/civicdesk_compiler/lib/src/site_builder.dart) explicitly labels `UTC` (matching `ClockCard` local date behavior).
- **Simplicity Linter Multi-Branch Regex Fix:** Fixed `class="cd-pass"(?=\s|>)` in [`tests/simplicity/lint.ts`](tests/simplicity/lint.ts#L234) so every multi-branch `.cd-pass` Action Pass section is strictly audited against the `<= 150` visible words gate.

### Oregon & Federal Statutory Fixes (`LAW-01` through `LAW-06`)
- **`LAW-01` (`us-or-id-records-core`):** [`registry/rules/courts_and_records/us-or/name-id-update.yaml`](registry/rules/courts_and_records/us-or/name-id-update.yaml) distinguishes DMV replacement fees under `ORS 807.370` (`$30` replacement driver license) vs. `ORS 807.410` (`$40` replacement ID card, homelessness fee waiver) plus `ORS 807.460` (`+$30` optional REAL ID fee), and cites `ORS 21.145` alongside `ORS 21.682` / `ORS 21.685` for the `$124` adult name/sex change petition fee.
- **`LAW-02` (`us-or-id-records-core`):** Clarifies Oregon Vital Records birth certificate amendment (`ORS 432.235`; `OAR 333-011-0271` to `-0275`): `$35` amendment fee + `$25` short-form / `$30` full-image certificate fee, and documents notarized administrative **Form OHA 2673** without needing a court order first for Oregon-born adults amending name/sex to support gender identity.
- **`LAW-03` (`us-or-id-records-core` — Federal Passport / SSA Sex Markers):** Models `fed_passport_ssa_sex_marker_litigation` under `decision_mode: in_court` (`Rule in court` badge). Accurately separates legal name updates on Form SS-5 (`$0`, `20 C.F.R. § 422.110`) and Forms DS-82 / DS-11 / DS-5504 from sex-marker litigation under EO 14168 and the Nov. 6, 2025 Supreme Court stay in *Trump v. Orr* (*Orr v. Trump*, No. 1:25-cv-10313, D. Mass., ongoing), warning residents that currently-issued `X`/updated passports remain valid until expiration whereas mailing one in risks reverting the sex marker to sex assigned at birth.
- **`LAW-04` (`us-or-renters-core` — 2026 -> 2027 Rent Cap Rollover):** [`registry/rules/renters_housing/us-or/renter-notices-and-aid.yaml`](registry/rules/renters_housing/us-or/renter-notices-and-aid.yaml) rolls cleanly on `2027-01-01` under `ORS 90.323` / `ORS 90.324` (`2025 c.387`) from `9.5%` (2026) to `10.0%` (2027) (`6.0%` fixed cap for `>30`-space manufactured dwelling parks/marinas), notes effective-date governance for late-2026 notices taking effect in 2027, removes hardcoded `(2026 9.5% Cap)` link-label staleness, and is tested at both `2026-12-15` and `2027-01-02` in [`registry/tests/us-or-renters-core.test.yaml`](registry/tests/us-or-renters-core.test.yaml).
- **`LAW-05` (`us-or-family-core`):** [`registry/rules/family_law/us-or/family-court-core.yaml`](registry/rules/family_law/us-or/family-court-core.yaml) explicitly cites `ORS 21.155` for dissolution/custody `$301` petition/response fees alongside `ORS 21.205` (`$167` modification) and `ORS 107.434` / `ORS 21.205(3)` (`$56` expedited parenting-time enforcement).
- **`LAW-06` (`us-or-benefits-core`):** [`registry/rules/benefits/us-fed/medicaid-floor.yaml`](registry/rules/benefits/us-fed/medicaid-floor.yaml) and [`registry/rules/benefits/us-or/ohp-snap-wic.yaml`](registry/rules/benefits/us-or/ohp-snap-wic.yaml) mark the 2027 OHP community-engagement medical frailty rule as `in_court`, accurately reflecting the Oct. 29, 2026 partial summary judgment in *Commonwealth of Massachusetts v. Oz* (No. 1:26-cv-12962, D. Mass.) vacating CMS's extra "significantly impairs ability to work" requirement while leaving the 5 statutory frailty categories and 12-month claims lookback intact.

---

## Workstreams 1 & 2: Ephemeral Vault, OOTS Preview, `.civicbundle`, PDF Prefill, Notices & Transfer

### Declarative Form Registry (`registry/forms/` + `registry/schemas/form.schema.json`)
Validated in `civicdesk_compiler` (`registry_validation.dart`), compiled to `/v1/forms/*.json` and `/v1/forms.json`, indexed in `/v1/index.json` and `/llms.txt`, and synced into Flutter `assets/registry_bundle.json`:

| `form_id` | `target_type` | Official PDF Asset / SHA-256 |
| --- | --- | --- |
| `or-ojd-fee-waiver` | `official_acroform_pdf` | `site-root/assets/forms/Gen-FeeWaiver-Applic-Decl.pdf` (`174,300` B raw / `163,879` B gz) · `da6483363ee0e4f116cfbf1fb6bcb66d44d9c9364301f823477f374d49886bc8` |
| `or-ojd-adult-name-sex` | `official_acroform_pdf` | `site-root/assets/forms/Name-and-Sex-Change-Packet-Adult.pdf` (`199,064` B raw / `190,279` B gz) · `23b05b61e734cce722d4b259b6bf3f4ef49e5b7337bce0e826b451fd34e013cb` |
| `or-tenant-90-453-release` | `printable_statutory_notice` | Printable statutory notice (`ORS 90.453`, `+3d` mail under `ORS 90.155`, forwarding address withheld) |
| `or-tenant-90-459-locks` | `printable_statutory_notice` | Printable statutory notice (`ORS 90.459`, `+3d` mail under `ORS 90.155`) |
| `or-tenant-90-300-deposit` | `printable_statutory_notice` | Printable statutory notice (`ORS 90.300`) |
| `or-one-renewal-transfer` | `portal_transfer_sheet` | Portal transfer sheet (1-tap field copy for Oregon ONE renewal) |
| `or-wic-adjunct-transfer` | `portal_transfer_sheet` | Portal transfer sheet (WIC `7 C.F.R. § 246.7(d)(2)(vi)` adjunctive deeming) |

### OOTS Evaluation, PDF Assembly & Cryptographic Parameters
- **Shared Disclosure Logic:** Pure Dart `evaluateDisclosure` (`packages/civicdesk_core/lib/src/engine/disclosure_evaluator.dart`) and TypeScript client `evaluateFormDisclosure` (`src/client/vault_packet.ts`) separate `disclosed` fields (with opt-out checkboxes for optional items) from `withheld` fields (`ORS 21.682` benefit deeming, `7 C.F.R. § 246.7(d)(2)(vi)` WIC adjunctive eligibility, and privacy-redacted fields such as forwarding address in safety notices).
- **Packet PDF Writer:** Pure Dart [`buildCivicPacketPdf`](packages/civicdesk_core/lib/src/pdf/pdf_packet_writer.dart) (`%PDF-1.7` interactive AcroForm) and browser `pdf-lib` generator write only `exportable` fields into AcroForm `/V` values, print `[WITHHELD]` statutory-deeming cover lines without leaking withheld PII, and on web verify SHA-256 digests (`crypto.subtle.digest("SHA-256")`) before appending copied pages from bundled official OJD PDFs (`ignoreEncryption: true`).
- **Encrypted `.civicbundle` (`civicbundle-v1`):** Implemented in [`src/client/vault_packet.ts`](src/client/vault_packet.ts):
  - **KDF:** `PBKDF2-SHA256`, `600,000` iterations (`PBKDF2_ITERATIONS = 600_000`; downgraded iteration counts rejected on import)
  - **Salt & IV:** Fresh `16-byte` CSPRNG salt + fresh `12-byte` CSPRNG IV via `crypto.getRandomValues`
  - **Cipher:** `AES-256-GCM` with `128-bit` authentication tag (`tagLength: 128`)
  - **Memory Hygiene:** Zeroes `passBytes` / `plainBytes` / `decryptedBytes` via `.fill(0)` in `finally` blocks; keeps entered facts strictly in closure RAM `Map`; wipes RAM and DOM inputs on explicit wipe button, `pagehide`, persisted `pageshow`, and `Quick Exit`; preserves zero cookies, `localStorage`, `sessionStorage`, or `IndexedDB`.
- **Offline Flutter 3.50 Parity:** [`VaultMemoryStore`](apps/civicdesk_app/lib/data/vault_memory_store.dart), [`PacketPrepSection`](apps/civicdesk_app/lib/ui/core/widgets/packet_prep_section.dart), and [`app_router.dart`](apps/civicdesk_app/lib/ui/core/routing/app_router.dart) (`onQuickExit` wipes `VaultMemoryStore`).

---

## Workstream 3: Algedonic Agency & Counter Drift Log

- **Schema & Entries:** [`registry/schemas/drift.schema.json`](registry/schemas/drift.schema.json), [`DriftEntry`](packages/civicdesk_core/lib/src/models/drift.dart), and `4` validated YAML records in [`registry/drift/`](registry/drift/):
  1. `or-ojd-21-682-fee-waiver-oververification` (`OR-FAM-01`, `resolved_in_rules`)
  2. `fed-passport-orr-stay` (`OR-ID-01`, `monitoring_in_court`)
  3. `fed-medicaid-mass-v-oz-vacatur` (`OR-BEN-11`, `monitoring_in_court`)
  4. `or-rent-cap-effective-year-rollover` (`OR-RENT-14`, `resolved_in_rules`)
- **Surfaces & Tooling:** Emitted to `/v1/drift.json`, rendered at `/open/#drift` on Web (`open_rules_page.dart`) and Flutter (`open_rules_screen.dart`), and scaffolded/validated via [`src/watchers/scaffold-drift.ts`](src/watchers/scaffold-drift.ts) (`npm run drift:scaffold`).

---

## Workstream 4: Three-Branch `$0` Statutory Watchers & Legislative Radar

- **Watchers (`src/watchers/run.ts`):**
  - Oregon Revised Statutes chapter & `Note:` session-law extractor (`extractOrsSessionLawNotes`) + Oregon DAS annual rent-cap parser (`extractDasRentCaps`) + baseline tracking (`registry/watchers/baseline.json`).
  - Official PDF asset SHA-256 verification (`verifyBundledFormChecksums`).
  - LegiScan free-tier API integration (`SKIPPED_NO_API_KEY` clean fallback when unconfigured) and CourtListener REST API v4.7 (`parseCourtListenerDockets` for *Massachusetts v. Oz* `1:26-cv-12962` and *Orr v. Trump* `1:25-cv-10313`).
  - `--offline-check` mode for air-gapped CI validation (`33` unique primary URLs `<= 90` days + PDF SHA-256 verification).
  - `.radar-report.md` report generation with optional CI-only `GEMINI_API_KEY` candidate YAML diff synthesis (zero live user LLM calls).
- **CI/Automation Workflows:** [`.github/workflows/radar.yml`](.github/workflows/radar.yml), deduplicated [`.github/workflows/watchers.yml`](.github/workflows/watchers.yml), and [`.github/workflows/ci.yml`](.github/workflows/ci.yml).

---

## Workstream 5: Measured Wire Budgets, Usability Protocol & Final Verification Matrix

- **Usability Protocol:** [`docs/usability/phase2-validation-protocol.md`](docs/usability/phase2-validation-protocol.md)
- **Measured `dist/` Asset Sizes:**
  - `/assets/site.6a33b4dc.css`: `35,886` B raw / `5,998` B gzip (`sha256: 6a33b4dc472c80321e4ffc4b628c7271c87330c0b4fe172bbd38e4f718dd6efe`)
  - `/assets/theme-init.206055cd.js`: `351` B raw / `230` B gzip (`sha256: 206055cd9ad20e8ada5a4b6565e63665310c34b587c608658546dfe27d69a529`)
  - `/assets/app.cdc742d6.js`: `26,671` B raw / `8,178` B gzip (`sha256: cdc742d6868e37c87e468c028e7db958fa03421d75e3e8add5dd1cd7b08f25ce`)
  - `/assets/fonts/atkinson-hyperlegible-next-latin-{400,700}-normal.woff2`: `12,096` B + `12,732` B (`24,828` B combined)
  - `/assets/vault-packet.6b7f19ac.js` (lazy dynamic `import()` on `<details>` toggle only, `0` B initial load): `451,172` B raw / `185,631` B gzip (`sha256: 6b7f19ac479854a3309d8b01fe28f2d0b7dc635cd8c20ed7eb8d98cc1597c31b`)
- **Measured Initial Route Wire Transfer (`gzip(html) + gzip(css) + gzip(theme_init_js) + gzip(app_js) + 24,828 B woff2`, Hard Ceiling `51,200` B / `50.0 KB`):**
  - Maximum across all `51` HTML routes (`/bridges/`): **`46,972` B (`45.9 KB`)** (`htmlRaw=40,216` B, `htmlGz=7,738` B)
  - `/open/`: `46,878` B (`htmlRaw=24,480` B, `htmlGz=7,644` B)
  - `/or/id-records/`: `46,742` B (`htmlRaw=52,204` B, `htmlGz=7,508` B)
  - `/or/safety-options/`: `46,384` B (`htmlRaw=38,478` B, `htmlGz=7,150` B)
  - `/or/benefits/renewal/expansion_19_64/`: `44,931` B (`htmlRaw=19,099` B, `htmlGz=5,697` B)
  - `/or/family/served_papers/yes/`: `44,747` B (`htmlRaw=18,641` B, `htmlGz=5,513` B)
  - `/`: `41,690` B (`htmlRaw=7,775` B, `htmlGz=2,456` B)
  - `/404.html`: `41,660` B (`htmlRaw=8,258` B, `htmlGz=2,426` B)

### Final Verification Gate Results (100% Pass)

| Command | Result | Verified Scope |
| --- | --- | --- |
| `npx tsc --noEmit` | **PASS** (`0` errors) | `src/client/`, `src/watchers/`, `tests/` |
| `npm run test:watchers` | **PASS** (`6/6` tests) | ORS Notes, DAS caps, PDF SHA-256, LegiScan/CourtListener, `scaffold-drift` CLI |
| `npm run drift:scaffold -- --dry-run ...` | **PASS** (`exit 0`) | Registry workflow/criterion/test-case cross-validation |
| `npx tsx src/watchers/run.ts --offline-check` | **PASS** (`3/3` checks) | 33 unique primary `.gov`/court URLs `<= 90d` + both bundled PDF SHA-256s |
| `dart run packages/civicdesk_compiler/bin/build.dart --sync-app-bundle` | **PASS** (`build_id=f08543ea`) | 5 workflows, 10 bridges, 7 forms, 4 drift entries, 58 conformance cases, 50 routes + `404.html`, synced Flutter bundle |
| `npm run test:rules` | **PASS** (`0` analyze issues, `32/32` tests) | `dart analyze --fatal-infos` + `dart test` (`civicdesk_core`, `civicdesk_compiler`, `civicdesk_web`) |
| `npm run test:html` | **PASS** (`exit 0`) | `html-validate "dist/**/*.html"` across all 51 HTML files |
| `npm run test:simplicity` | **PASS** (`51/51` HTML routes) | Wire budget (`<= 45.9 KB`), Layer 0/1/branch word caps, choice/prompt/step caps, SVG & Quick Exit scope |
| `npm run test:a11y` | **PASS** (`120/120` tests, `2.3m`) | WCAG 2.2 AA/AAA `7:1` Light/Dark/Forced-Colors, 320px/360px zoom reflow, no-JS flows, `/v1/`, `404.html`, Algedonic URLs, OOTS `pdf-lib` AcroForm + official PDF merge, Web Crypto `.civicbundle`, `pageshow` safety wipe, zero cookies/storage/`IndexedDB` |
| `cd apps/civicdesk_app && flutter analyze --fatal-infos && flutter test` | **PASS** (`0` analyze issues, `30/30` tests) | Flutter 3.50 WCAG Light/Dark/High-Contrast/320dp reflow + end-to-end resident, `PacketPrepSection` `%PDF-1.7`, `VaultMemoryStore` wipe & `OpenRulesScreen` drift log tests |
