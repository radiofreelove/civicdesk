# CivicDesk Phase 1 Remediation & Phase 2 Implementation Audit Manifest

- **Repository:** `radiofreelove/civicdesk` (`https://civicdesk.net`)
- **Branch:** `feature/phase-2-vault-prefill-watchers`
- **Build Stamp:** `as_of=2026-12-04` (`UTC`), `build_id=f08543ea`
- **Generated Counts:** 15 workflows (OR, WA, UT), 10 Rung 5/6 bridges (8 proof views), 7 declarative forms, 4 drift log entries, 138 executable registry conformance scenarios, 50 routes indexed in `dist/v1/index.json` + `dist/404.html` (`51` HTML files in `dist/`).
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

## External Audit Remediation (2026-12-04, base `3423eeb`, branch `feature/audit-p0-p1-remediation`)

| ID | Finding | Resolution | Test coverage |
| --- | --- | --- | --- |
| P0 | `site-root/_headers` lacks `Cache-Control: no-store` for safety-sensitive routes | **False positive.** `SiteBuilder._buildHeadersFile` (`packages/civicdesk_compiler/lib/src/site_builder.dart`) appends a generated `/<slug>/*  Cache-Control: no-store` block for every `safety_sensitive` workflow into `dist/_headers`; live `curl -sI https://civicdesk.net/or/id-records/` returned `cache-control: no-store` on 2026-12-04. Static blocks were **not** duplicated into `site-root/_headers` (Cloudflare would merge duplicate values). | New simplicity-linter gate `auditSafetyNoStore` fails the build if any `safety_sensitive` route lacks the block in `dist/_headers` (2/2 pass); existing Playwright header test asserts `no-store` per safety route. |
| P1a | `resolveAsOfDate` used the UTC date (evening Pacific builds stamped tomorrow) | Fallback now resolves the `America/Los_Angeles` civil date via pure-Dart `toPacificWallClock` (US DST rule: 2nd Sun Mar 10:00Z → 1st Sun Nov 09:00Z). Footer build stamp labeled `PT` (`asOfTimeZoneLabel`). Flutter consumes the same core function (parity). | `calendar_test.dart`: audit exact case `2026-12-04T01:00Z → 2026-12-03`, PST/PDT boundary + summer-evening cases, floor/override precedence; `assets_and_logic_test.dart`: 2027-01-01 rent-cap cutover at Pacific midnight (`00:05Z Jan 1 → 2026-12-31`). Playwright: footer stamp matches `… PT`, never `UTC`. |
| P1b | Simplicity linter blind to DOM-injected `vault_packet.ts` copy | `auditVaultPanelCopy` in `tests/simplicity/lint.ts` extracts every literal flowing into `.textContent =` / `createTextNode()` in `renderPanel` (excluding the collapsed `.civicbundle` drawer body), plus the longest `setStatus` line. **Hard gate: static chrome ≤ 150 words (measured 93).** It also measures per-form totals including registry labels. | Runs in `npm run check`; fails if render markers disappear (anti-gaming). |
| P2 | `stewardEmail` placeholder | Unchanged; owner to confirm `packages/civicdesk_core/lib/src/models/jurisdiction.dart` `stewardEmail`. | n/a |

> **Open owner decision (from P1b measurement):** per-form packet panels including registry field labels (counted twice: chip + input) measure 200–266 words (max `or-wic-adjunct-transfer` = 266). The panel lives inside a collapsed Layer 2 `<details>` drawer, so this is reported and **ratcheted** (`VAULT_PANEL_RATCHET_WORDS = 266`, may not grow) rather than failed. Choose: simplify the panel (e.g., drop duplicated chip labels) or formally classify it as Layer 2.

### Final green verification (2026-12-04)

| Command | Result |
| --- | --- |
| `dart run packages/civicdesk_compiler/bin/build.dart --sync-app-bundle` | 5 workflows, 10 bridges, **58/58 conformance cases**, 50 HTML routes |
| `npx tsc --noEmit` | 0 errors |
| `npm run check` → `test:rules` | `dart analyze --fatal-infos` clean; **35/35 Dart tests** (core + compiler + web) |
| `npm run check` → `test:html` | html-validate clean |
| `npm run check` → `test:simplicity` | 51 routes, max wire **45.9 KB ≤ 50 KB**; no-store 2/2; vault static chrome 93 ≤ 150 |
| `npm run check` → `test:a11y` (Playwright) | **121/121 passed** |
| `flutter analyze --fatal-infos` | No issues |
| `flutter test` | **30/30 passed** |

## Layer 2 Packet Panel & Jurisdiction Civil Time (2026-12-04, branch `feature/layer2-panel-and-jurisdiction-tz`)

| Item | Change | Gate / tests |
| --- | --- | --- |
| Packet panel reclassified as **Layer 2 form workspace** | `tests/simplicity/lint.ts`: `VAULT_PANEL_RATCHET_WORDS = 266` replaced by two fixed gates: **static panel chrome ≤ 150 words** (measured 92) and **every `registry/forms/*.yaml` field `label` / `portal_field_label` ≤ 12 words** (50 fields, max 11). Per-form rendered totals are reported for information only (max 242, `or-wic-adjunct-transfer`). | `npm run test:simplicity` |
| No duplicate field names | `src/client/vault_packet.ts`: the top strip appears only when facts are withheld (shielded facts with no input below). The "included" chips are gone. Each disclosed field renders once. Optional fields get a visible **Include** checkbox on the label row (screen readers hear "Include ‹field label›"; WCAG 2.5.3 label in name, 3.3.2 labels). The target is ≥44×44 px (`.cd-pkt-include`). An omitted field keeps its row so it can be re-included, and focus returns to its checkbox. | Playwright Phase 2 E2E: zero chips, one row per field, `Include …` accessible name, ≥44 px box, omit → input removed / row kept / checkbox focused, re-include → input restored, plus Axe on the open drawer |
| Phase 3 timezone readiness | New `CivilTimeRule` (`standardUtcOffsetHours`, `observesUsDst`, `label`, `ianaId`) with `pacific` (−8/−7, PT) and `mountain` (−7/−6, MT) presets, as `JurisdictionConfig.civilTime` (Oregon → `pacific`). `toCivilWallClock(instant, rule)` derives the US DST transitions from the standard offset. `resolveAsOfDate(jurisdiction:)` defaults to the default jurisdiction. `toPacificWallClock` is kept as a wrapper. | `calendar_test.dart`: Oregon PT and IANA ID match, MT (Utah stub) DST boundaries and dates, PT vs MT `as_of` for the same instant, non-DST (Arizona-style) rule |

### Verification (2026-12-04)

| Command | Result |
| --- | --- |
| `dart run packages/civicdesk_compiler/bin/build.dart --sync-app-bundle` | **58/58 conformance cases**, 50 routes |
| `npx tsc --noEmit` | 0 errors |
| `npm run check` | analyze clean; **39/39 Dart tests**; html-validate clean; simplicity (max wire **45.9 KB**, no-store 2/2, chrome 92/150, label max 11/12); **121/121 Playwright** |
| `flutter analyze --fatal-infos` / `flutter test` | No issues / **30/30** |

## QC Continuity, Packet Scoping & Web/Flutter Polish (2026-12-04, branch `feature/qc-continuity-and-polish`)

| Item | Change | Gate / tests |
| --- | --- | --- |
| 1. Mixed-authority pass header badges | Added canonical `DecisionMode.mixedHeaderLabel` (`Mixed rule types`) and `DecisionMode.mixedSublineFor(...)` (`Steps below: <ordered labels>.`, falling back to `shortMeaning` when single-mode) in `packages/civicdesk_core/lib/src/models/enums.dart`. Wired Web `PassHeaderAuthority` and Flutter `ActionPassCard` / `AuthorityPill.mixed`, retiring `"Varies by step"`, `"See each step below."`, and `"Look at the label on each step below"` while preserving all 4 single-mode labels (`Set by law`, `Case-by-case`, `Challenged in court`, `Varies locally`) and trimming 2–5 words across 3 registry rule files to keep every Layer 1 pass `<= 150` visible words. | `forms_and_pdf_test.dart`, `components_test.dart`, `tests/simplicity/lint.ts`, `tests/a11y/site.spec.ts`, `widget_flow_test.dart` |
| 2. Triage questions vs. action steps | Renamed intermediate triage progress counter from `Step X of Y` to `Question X of Y` (`question_page.dart`, `triage_screen.dart`). Removed `'Step X of Y done · '` prefix on Action Passes (`action_pass.dart`, `action_pass_card.dart`) so all 5 workflows show `'Your pass checklist: print or show at the counter.'`. | `components_test.dart`, `tests/simplicity/lint.ts`, `tests/a11y/site.spec.ts`, `widget_flow_test.dart` |
| 3. Single-page privacy chips & `/helpers/` copy | Omitted in-card `.cd-scenario-line` answer chips when `!standalone` (`/or/id-records/`, `/or/safety-options/`, and Flutter `SafetyWorkflowScreen`) while keeping `chips + Change` on standalone multi-page passes. Added single-page privacy switch note (`Name & ID` and `Lease & Safety`) beside `Change` on `/helpers/`. | `tests/a11y/site.spec.ts`, `widget_flow_test.dart` |
| 4. Progressive `Print` button & cover-slip button labels | Added progressive-JS `Print` button (`[data-cd-pass-print="true"]`, `>= 44x44px`, AAA contrast, hidden via `.cd-js-only` when JS is disabled) in the pass header bar. Renamed cover-slip buttons to `Print with cover slip` and `Copy cover slip`. | `components_test.dart`, `tests/a11y/site.spec.ts` (JS + `javaScriptEnabled: false` + Axe) |
| 5. Packet prep scoping, citation dedupe & plain-English copy | Scoped benefit-deeming toggle (`usesBenefitDeeming` / `formUsesBenefitDeeming`) strictly to `or-ojd-fee-waiver` and `or-wic-adjunct-transfer` (never `ORS 90.453` / `90.459` / `90.300` tenant notices). Deduplicated back-to-back form heading citations across `registry/forms/*.yaml`, `FormDefinition.displayHeading`, and `formatFormHeading`. Replaced `"browser RAM"` / `"RAM only"` and technical counts with plain-English copy on Web and `'· Clears when app closes'` + single-render optional `Include` checkboxes (`>= 48x48dp`) in Flutter `PacketPrepSection`. | `forms_and_pdf_test.dart`, `compiler_conformance_test.dart`, `tests/simplicity/lint.ts`, `tests/a11y/site.spec.ts`, `accessibility_test.dart`, `widget_flow_test.dart` |
| 6. Build stamp commit SHA & pass footer order | `CivicSiteBuilder.resolveCommitShortSha` checks `WORKERS_CI_COMMIT_SHA` and `CF_PAGES_COMMIT_SHA` before `git rev-parse --short=8 HEAD`. Unified pass footer order (`Shelter, rent & local help: call 211 · Legal aid: Oregon Law Help`) across `action_pass.dart`. | `compiler_conformance_test.dart`, `components_test.dart`, `tests/a11y/site.spec.ts` |

### Verification (2026-12-04)

| Command | Result |
| --- | --- |
| `dart run packages/civicdesk_compiler/bin/build.dart --sync-app-bundle` | **58/58 conformance cases**, 50 routes, synced `apps/civicdesk_app/assets/registry_bundle.json` |
| `npx tsc --noEmit && npm run test:watchers` | `0` TS errors; **6/6** watcher tests |
| `npm run check` | `dart analyze --fatal-infos` clean; **43/43 Dart tests**; `html-validate` clean (`51` HTML files); simplicity passed (`51` routes, max wire **46.8 KB ≤ 50.0 KB**, safety `no-store` `2/2`, static chrome **95/150** words, label max **11/12**); **123/123 Playwright** tests |
| `cd apps/civicdesk_app && flutter analyze --fatal-infos && flutter test` | `0` analyze issues; **32/32 Flutter** WCAG & widget tests |

## Pillar 3 Public Discovery, Link Previews & Scoped JSON-LD (2026-12-04, branch `feature/pillar3-discovery-and-metadata`)

| Item | Change | Gate / tests |
| --- | --- | --- |
| 1. Shared origin, `/robots.txt` & `/sitemap.xml` | Defined single canonical origin constant `JurisdictionRegistry.canonicalOrigin` (`https://civicdesk.net`) shared by `CivicSiteBuilder`, `CivicLayout`, `HomePage`, and `OpenRulesPage`. Added `CivicSiteBuilder.buildSitemapXml` (UTF-8 `sitemaps.org/schemas/sitemap/0.9`, all `50` canonical trailing-slash public routes with `<lastmod>`, excluding `404.html` and redirect-only legacy paths) and `CivicSiteBuilder.buildRobotsTxt` (welcoming search & AI crawlers under CC BY 4.0 with links to `/llms.txt`, `/v1/index.json`, and `Sitemap: https://civicdesk.net/sitemap.xml`). Indexed `robots_txt`, `sitemap_xml`, and `og_card` in `/v1/index.json`. | `compiler_conformance_test.dart`, `tests/simplicity/lint.ts`, `tests/a11y/site.spec.ts` |
| 2. Canonical links, OpenGraph tags & CORP-safe `og-card.png` | Generated a calm, high-contrast `1200x630` matte Courthouse Ledger PNG (`20.2 KB ≤ 25.0 KB`, self-hosted Atkinson Hyperlegible Next, zero stock/AI art) at `site-root/assets/og-card.png`, validated and copied to `dist/assets/og-card.png`. Added `/assets/og-card.png` block in `site-root/_headers` detaching `! Cross-Origin-Resource-Policy` before setting `Cross-Origin-Resource-Policy: cross-origin` and `Cache-Control: public, max-age=86400` (and updated `tests/a11y/serve.ts` with `.xml`/`.png` MIME types and Cloudflare `!` detach + comma-join emulation). Passed `canonicalPath` (`null` on `404.html`) into `CivicLayout` to emit `rel="canonical"` + `og:url` on non-404 routes and `og:site_name`/`og:type`/`og:title`/`og:description`/`og:image*`/`twitter:card` strictly inside `<meta>` tags (never fetched on page load). | `components_test.dart`, `compiler_conformance_test.dart`, `tests/simplicity/lint.ts`, `tests/a11y/site.spec.ts` |
| 3. Scoped JSON-LD (`/` & `/open/`) & strict inline-script gate | Added `encodeSafeJsonLd` (escaping `<`, `>`, `&`, U+2028/U+2029 and rejecting `GovernmentService`/`GovernmentOrganization`/`LegalService`) and optional `jsonLd` on `CivicLayout`, emitting `<script type="application/ld+json">` strictly on `/` (`WebSite`, `isAccessibleForFree: true`, CC BY 4.0) and `/open/` (`Dataset` with `DataDownload` distribution to `/v1/index.json`). Extended `tests/simplicity/lint.ts` to permit validated `application/ld+json` strictly on `/` and `/open/` while failing immediately on any executable inline `<script>`. | `components_test.dart`, `html-validate`, `tests/simplicity/lint.ts`, `tests/a11y/site.spec.ts` (zero CSP/console errors under `script-src 'self'`) |

### Verification (2026-12-04)

| Command | Result |
| --- | --- |
| `dart run packages/civicdesk_compiler/bin/build.dart --sync-app-bundle` | **58/58 conformance cases**, 50 routes, `robots.txt` + `sitemap.xml` + `assets/og-card.png`, synced `apps/civicdesk_app/assets/registry_bundle.json` |
| `npx tsc --noEmit && npm run test:watchers` | `0` TS errors; **6/6** watcher tests |
| `npm run check` | `dart analyze --fatal-infos` clean; **45/45 Dart tests**; `html-validate` clean (`51` HTML files); simplicity passed (`51` routes, max wire **46.9 KB ≤ 50.0 KB**, `og-card.png` **20.2 KB ≤ 25.0 KB**, safety `no-store` `2/2`, static chrome **95/150** words, label max **11/12**); **124/124 Playwright** tests |
| `cd apps/civicdesk_app && flutter analyze --fatal-infos && flutter test` | `0` analyze issues; **32/32 Flutter** WCAG & widget tests |

## Post-Phase-3 Audit Fixes (2026-12-05, branch `fix/post-phase3-audit-impl`)

- **Utah District Court fees (Utah Code § 78A-2-301, as amended by Laws of Utah 2026, ch. 284 / SB 283, eff. 2026-05-06):** Dissolution of Marriage petition fee `$325` -> `$350` (§ 78A-2-301(1)(b)(iv)); Petition to Modify Decree fee `$130` -> `$100` (§ 78A-2-301(1)(q)); `$130` retained for initial divorce counterpetitions (§ 78A-2-301(1)(d)(iv)). Verified against le.utah.gov code text on 2026-12-05.
- **Utah DLD fees and ID waiver pinpoint (Utah Code § 53-3-105):** Duplicate Class D license fee `$18` -> `$23` (§ 53-3-105(25); `$18` is the original motorcycle endorsement application fee, § 53-3-105(4)); unhoused ID card fee-waiver pinpoint corrected from § 53-3-105(39) to § 53-3-105(30)(c) in the rule YAML and the UT ID records test. Note: § 53-3-105(39) is a separate under-26 original-license waiver and is retained where the text cites it for a Class D license.
- **UTF-8 headers and cutover ordering:** Added `Content-Type: text/plain; charset=utf-8` blocks for `/llms.txt` and `/robots.txt` in `site-root/_headers`; moved the `CF_DEPLOY_HOOK_URL` step after the PR step in `.github/workflows/scheduled-cutover.yml` so Cloudflare rebuilds main last.
- **Verification dates:** Aligned remaining `last_verified: "2026-11-30"` entries (4 fact files and `medicaid-floor.yaml`) to `2026-12-04`.
