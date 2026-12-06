# CivicDesk Audit & Architecture Manifest

- **Repository:** `radiofreelove/civicdesk` (`https://civicdesk.net`)
- **Branch:** `chore/multistate-web-copy-and-manifest-sync`
- **Build Stamp:** `as_of=2026-12-06` (`PT` / `MT` via `JurisdictionConfig.civilTime`; `as_of_by_jurisdiction: us-or=2026-12-06, us-wa=2026-12-06, us-ut=2026-12-06`), `commit_sha=9893cce1`, `registry_digest=041e9833` (live build stamps resolve `WORKERS_CI_COMMIT_SHA` / `CF_PAGES_COMMIT_SHA` / `git rev-parse --short=8 HEAD`; `CivicRegistryBundle` separates `registry_digest` from `commit_sha`).
- **Generated Counts:** `15` concrete workflows across Oregon (`5`), Washington (`5`), and Utah (`5`); `15` unique Rung 5/6 statutory bridges (`6` federal + `4` OR + `3` WA + `2` UT, rendering `10` in OR, `9` in WA, `8` in UT; `8` proof views); `14` zero-PII facts; `2` reconciliation concepts (`income`, `household`); `9` declarative forms; `4` drift log entries; `138` executable registry conformance scenarios (`138 / 138` passed across `15` suites); `156` HTML routes indexed in `dist/v1/index.json` and `dist/sitemap.xml` + `dist/404.html` (`157` HTML files in `dist/`).
- **Architecture Invariants:** 100% Cloudflare Workers Static Assets (`wrangler.jsonc` `assets.directory = "./dist"`, zero paid Worker scripts, zero KV/D1/databases, zero runtime LLM calls), pure Dart 3.14 domain/evaluation/PDF core (`packages/civicdesk_core/`), pure static Jaspr SSG (`apps/civicdesk_web/lib/main.server.dart` only, zero `@client`, zero inline `<style>` or `<script>`), offline Flutter 3.50 parity (`apps/civicdesk_app/` via `assets/registry_bundle.json`), zero cookies, zero `localStorage`, zero `sessionStorage`, zero `IndexedDB`, `Referrer-Policy: no-referrer`, and `Content-Security-Policy: default-src 'self'; script-src 'self'; style-src 'self'`.

---

## Centralized Steward Contact

- **Configured Value:** `JurisdictionRegistry.steward` -> `stewardName: 'the Editor'`, `stewardEmail: 'editor@civicdesk.net'` at [`packages/civicdesk_core/lib/src/models/jurisdiction.dart`](packages/civicdesk_core/lib/src/models/jurisdiction.dart).
- **Usage:** Public steward contact (`"the Editor" <editor@civicdesk.net>`) across `civicdesk.net`, `/about/`, `/llms.txt`, `/v1/index.json`, flyers, and `mailto:` rule-error links.

---

## Verification Metrics Snapshot (`9893cce1` / `as_of=2026-12-06`)

### Route Gzipped Wire Sizes (`zlib` level 9)
- **Shared Core Assets Loaded on Initial Page View (`16,062` B / `15.7 KB` gzipped total):**
  - `site.<hash>.css`: `6,247` B gzipped (`37,854` B raw)
  - `theme-init.<hash>.js`: `243` B gzipped (`411` B raw)
  - `app.<hash>.js`: `9,572` B gzipped (`31,986` B raw)
  - Self-hosted Atkinson Hyperlegible Next WOFF2 fonts: `24.2 KB` (`24,828` B raw across 400 + 700 weights; heaviest route `/or/safety-options/` total wire transfer `49.6 KB <= 50.0 KB` including fonts, matching `npm run test:simplicity`)
  - *(Note: `vault-packet.<hash>.js` (`187,878` B gzipped / `457,939` B raw) is lazy-loaded only upon packet builder interaction.)*
- **HTML Distribution Across All `157` Pages in `dist/` (all strictly `<= 50 KB` / `51,200` B wire budget):**
  - Minimum HTML: `/404.html` — `2,215` B gzipped (`7,237` B raw; `18,277` B / `17.8 KB` total with core CSS+JS)
  - Median HTML: `/or/renters/eviction_sealing/` — `4,694` B gzipped (`15,644` B raw; `20,756` B / `20.3 KB` total with core CSS+JS)
  - Maximum HTML: `/or/safety-options/` — `9,829` B gzipped (`64,929` B raw; `25,891` B / `25.3 KB` total with core CSS+JS)
- **Representative Route Sizes:**

| Route | HTML Raw (B) | HTML Gzipped (B) | Core Assets Gzipped (B) | Total Wire Gzipped (B / KB) |
| --- | ---: | ---: | ---: | ---: |
| `/` | 7,522 | 2,301 | 16,062 | 18,363 (`17.9 KB`) |
| `/or/` | 8,756 | 2,644 | 16,062 | 18,706 (`18.3 KB`) |
| `/wa/` | 8,752 | 2,638 | 16,062 | 18,700 (`18.3 KB`) |
| `/ut/` | 8,722 | 2,630 | 16,062 | 18,692 (`18.3 KB`) |
| `/open/` | 32,096 | 9,410 | 16,062 | 25,472 (`24.9 KB`) |
| `/about/` | 7,174 | 2,754 | 16,062 | 18,816 (`18.4 KB`) |
| `/about/rebuild/` | 9,628 | 3,730 | 16,062 | 19,792 (`19.3 KB`) |
| `/404.html` | 7,237 | 2,215 | 16,062 | 18,277 (`17.8 KB`) |
| `/or/safety-options/` (max) | 64,929 | 9,829 | 16,062 | 25,891 (`25.3 KB`) |

### Conformance Test Totals
- **Total Executable Conformance Scenarios:** `138` scenarios across `15` workflow suites (`us-or-*`, `us-wa-*`, `us-ut-*` — 5 workflows per state).
- **Result:** `138 / 138` passed (`conformance_cases_passed: 138` in `dist/v1/index.json` and `apps/civicdesk_app/assets/registry_bundle.json`).

### Primary Source Verification Counts
- **Total Primary Source Citations in Compiled `/v1/` Outputs:** `252` URL citations across `rules/*.json`, `facts.json`, `concepts.json`, `bridges.json`, `forms.json`, and `drift.json`.
- **Unique Primary URLs:** `110` unique URLs (`100` `.gov` domains + `10` official state/legal-directory URLs such as `secure.sos.state.or.us`, `www.doj.state.or.us`, `www.washingtonconnection.org`, `www.wahealthplanfinder.org`, `www.osbar.org`, and `oregonlawhelp.org`).
- **Verification Timestamps (`source_retrieved`):** All entries verified between `2026-11-30` and `2026-12-05`.

---

## Core Architecture & Guarantees

### 1. Executable Open-Rule Engine & Multi-State Overlays
- **Registry (`registry/`):** Validated YAML backed by JSON Schema 2020-12 (`registry/schemas/`), supporting `extends:` layer-cake inheritance, `effective_from`/`effective_to` temporal validity, and typed `JurisdictionConfig` (`us-or`, `us-wa`, `us-ut`) with `JurisdictionRegistry.resolve` throwing `ArgumentError` on unknown jurisdiction codes.
- **Civil Time (`packages/civicdesk_core/lib/src/engine/as_of.dart`):** `parseIsoDateUtc` and `toCivilWallClock` resolve jurisdiction civil dates (`PT` for Oregon/Washington, `MT` for Utah via `JurisdictionConfig.civilTime`) without UTC off-by-one drift. Footer build stamps and `/v1/` metadata label the jurisdiction's civil timezone (`PT` / `MT`).
- **Safety & Privacy Scoping:** `SiteBuilder._buildHeadersFile` generates `Cache-Control: no-store` blocks in `dist/_headers` for both the bare path and wildcard subpath of every `safety_sensitive: true` route (`/or/id-records`, `/or/id-records/*`, `/or/safety-options`, `/or/safety-options/*`, `/wa/id-records`, `/wa/id-records/*`, `/wa/safety-options`, `/wa/safety-options/*`, `/ut/id-records`, `/ut/id-records/*`, `/ut/safety-options`, `/ut/safety-options/*`), verified by `auditSafetyNoStore` in `tests/simplicity/lint.ts`. `Exit this page` (`https://www.weather.gov`, triple-`Shift`, DOM/RAM/clipboard wipe) is strictly scoped to `safety_sensitive: true` routes.

### 2. Ephemeral Vault, OOTS Minimal Disclosure & `.civicbundle`
- **Declarative Forms (`registry/forms/`):** `9` validated forms across OR, WA, and UT (`or-ojd-fee-waiver`, `or-ojd-adult-name-sex`, `or-tenant-90-453-release`, `or-tenant-90-459-locks`, `or-tenant-90-300-deposit`, `or-one-renewal-transfer`, `or-wic-adjunct-transfer`, plus WA/UT statutory notice & transfer forms).
- **Shared Disclosure & JSON-Logic Parity:** Pure Dart `evaluateDisclosure` (`packages/civicdesk_core/lib/src/engine/disclosure_evaluator.dart`) and TypeScript `evaluateFormDisclosure` / `evalSimpleJsonLogic` (`src/client/vault_packet.ts`) support `==`, `!=`, `in`, `!`, `<`, `<=`, `>`, `>=`, `and`, `or` and fail fast on unknown operators.
- **Encrypted `.civicbundle` (`civicbundle-v1`):** `PBKDF2-SHA256` (`600,000` iterations, downgraded iteration counts and non-`civicbundle-v1` formats rejected prior to key derivation) + `AES-256-GCM` (`16`-byte CSPRNG salt, `12`-byte IV, `128`-bit tag), zeroing key/plaintext buffers in `finally` blocks on both Web (`src/client/vault_packet.ts`) and Flutter (`apps/civicdesk_app/lib/data/civic_bundle_codec.dart`).
- **Mandatory Bundler Guard:** `scripts/build.mjs` and `tests/simplicity/lint.ts` hard-fail if `dist/assets/vault-packet.*.js` is missing or empty.

### 3. Multi-State Web Surfaces, Discovery, Bilingual Cover Slips & CI Automation
- **Multi-State Metadata & Recovery Routes:** Global routes (`/`, `/open/`, `/about/`, `/about/rebuild/`, `/404.html`) explicitly name Oregon, Washington, and Utah in `og:image:alt` and `/open/` Dataset JSON-LD (`spatialCoverage`); `/404.html` renders direct links to `/or/`, `/wa/`, and `/ut/`; and `/<state>/helpers/flyer/` pulls `jurisdiction.helplineSmsNote` so Washington flyers preserve the `211WAOD` SMS keyword.
- **Static Discovery & Headers (`site-root/`):** `/robots.txt`, `/sitemap.xml` (`156` canonical routes, excluding `404.html`), `/llms.txt` (`Content-Type: text/plain; charset=utf-8`), `og-card.png` (`1200x630`, `<= 25 KB`, `Cross-Origin-Resource-Policy: cross-origin`), scoped JSON-LD on `/` and `/open/` only, and `/v1/attestations/` static Open Benefit Attestation Profile.
- **Legacy Redirects & State Context (`site-root/_redirects`):** Clean `301` redirects from retired root paths (`/bridges/`, `/helpers/`, `/benefits/`, `/renters/`, `/family/`, `/id-records/`, `/safety-options/`) and `/or/benefits/renewal/no/` -> `/or/benefits/renewal/exempt_or_other/`, paired with state indicator/switcher links (`Oregon · Washington · Utah`) on `/<state>/bridges/` and `/<state>/helpers/`.
- **Bilingual Cover Slips:** Static Spanish (`Español`) citation line rendered directly inside the Layer 2 `<details>` cover-slip drawer in both `ActionPass` and `BridgesPage`, with progressive JS bilingual toggle support.
- **CI & Automated Watchers (`.github/workflows/`):**
  - `ci.yml` — full build, Dart/TS/HTML/simplicity/Playwright/Flutter verification gates.
  - `radar.yml` — twice-weekly (`cron: "0 14 * * 1,4"`) + `workflow_dispatch` `$0` statutory watchers (`npm run test:watchers && npm run watch:sources`: OLRC/eCFR, state URLs/checksums, LegiScan API, CourtListener REST API v4.7), uploading `radar-artifacts` (`watcher-report.json`, `.radar-report.md`) and creating/updating `policy-radar` issues on scheduled drift.
  - `scheduled-cutover.yml` — monthly & Jan. 1 `America/Los_Angeles` temporal cutover verification, automated cutover PR (`radar/scheduled-cutover-*`), and clean `CF_DEPLOY_HOOK_URL` trigger.
