# CivicDesk Audit & Architecture Manifest

- **Repository:** `radiofreelove/civicdesk` (`https://civicdesk.net`)
- **Branch:** `fix/consolidated-post-phase3-audit`
- **Build Stamp:** `as_of=2026-12-05` (`PT` / `JurisdictionConfig.civilTime`), `commit_sha=71eaef54` (live build stamps resolve `WORKERS_CI_COMMIT_SHA` / `CF_PAGES_COMMIT_SHA` / `git rev-parse --short=8 HEAD`; `CivicRegistryBundle` separates `registry_digest` from `commit_sha`).
- **Generated Counts:** `15` workflows across Oregon, Washington, and Utah; `15` unique Rung 5/6 statutory bridges (`10` in OR, `9` in WA, `8` in UT; `8` proof views); `9` declarative forms; `4` drift log entries; `138` executable registry conformance scenarios; `156` HTML routes indexed in `dist/v1/index.json` + `dist/404.html` (`157` HTML files in `dist/`).
- **Architecture Invariants:** 100% Cloudflare Workers Static Assets (`wrangler.jsonc` `assets.directory = "./dist"`, zero paid Worker scripts, zero KV/D1/databases, zero runtime LLM calls), pure Dart 3.14 domain/evaluation/PDF core (`packages/civicdesk_core/`), pure static Jaspr SSG (`apps/civicdesk_web/lib/main.server.dart` only, zero `@client`, zero inline `<style>` or `<script>`), offline Flutter 3.50 parity (`apps/civicdesk_app/` via `assets/registry_bundle.json`), zero cookies, zero `localStorage`, zero `sessionStorage`, zero `IndexedDB`, `Referrer-Policy: no-referrer`, and `Content-Security-Policy: default-src 'self'; script-src 'self'; style-src 'self'`.

---

## Centralized Steward Contact

- **Configured Value:** `JurisdictionRegistry.steward` -> `stewardName: 'the Editor'`, `stewardEmail: 'editor@civicdesk.net'` at [`packages/civicdesk_core/lib/src/models/jurisdiction.dart`](packages/civicdesk_core/lib/src/models/jurisdiction.dart).
- **Usage:** Public steward contact (`The Editor <editor@civicdesk.net>`) across `civicdesk.net`, `/about/`, `/llms.txt`, `/v1/index.json`, and `mailto:` rule-error links.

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

### 3. Discovery, Redirects, Bilingual Cover Slips & CI Automation
- **Static Discovery & Headers (`site-root/`):** `/robots.txt`, `/sitemap.xml` (`156` canonical routes, excluding `404.html`), `/llms.txt` (`Content-Type: text/plain; charset=utf-8`), `og-card.png` (`1200x630`, `<= 25 KB`, `Cross-Origin-Resource-Policy: cross-origin`), scoped JSON-LD on `/` and `/open/` only, and `/v1/attestations/` static Open Benefit Attestation Profile.
- **Legacy Redirects & State Context (`site-root/_redirects`):** Clean `301` redirects from retired root paths (`/bridges/`, `/helpers/`, `/benefits/`, `/renters/`, `/family/`, `/id-records/`, `/safety-options/`) and `/or/benefits/renewal/no/` -> `/or/benefits/renewal/exempt_or_other/`, paired with state indicator/switcher links (`Oregon · Washington · Utah`) on `/<state>/bridges/` and `/<state>/helpers/`.
- **Bilingual Cover Slips:** Static Spanish (`Español`) citation line rendered directly inside the Layer 2 `<details>` cover-slip drawer in both `ActionPass` and `BridgesPage`, with progressive JS bilingual toggle support.
- **CI & Automated Watchers (`.github/workflows/`):**
  - `ci.yml` — full build, Dart/TS/HTML/simplicity/Playwright/Flutter verification gates.
  - `radar.yml` — scheduled three-branch `$0` statutory watchers (`src/watchers/run.ts`: OLRC/eCFR, LegiScan API, CourtListener REST API v4.7) and `.radar-report.md` synthesis.
  - `scheduled-cutover.yml` — monthly & Jan. 1 `America/Los_Angeles` temporal cutover verification, automated cutover PR (`radar/scheduled-cutover-*`), and clean `CF_DEPLOY_HOOK_URL` trigger.
