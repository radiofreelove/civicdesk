# CivicDesk

Machine-readable government rules, executable conformance tests, and ultra-simple visual action passes—built from scratch on the [Searchlight Institute blueprint](https://www.searchlightinstitute.org/research/integrated-benefits-our-vision-for-america-gov/) for [civicdesk.net](https://civicdesk.net).

> CivicDesk is an independent public-interest project. It is **not** run or endorsed by any government agency or court and does **not** provide legal advice. Read [CHARTER.md](./CHARTER.md) for the transparent background of this clean-slate rebuild.

## Architecture: 4 Registries, 1 Engine, 2 Static Surfaces

- **4 Git-Versioned YAML Registries (`registry/`):**
  - `registry/rules/` — Layered criteria (`extends:` federal → state → county), effective dates, `rule_bound` vs. `judgment_bound` discretion bounds, legal-proof floors vs. common oververification, and executable JSON Logic expressions.
  - `registry/facts/` — Zero-PII Authoritative Fact Catalog (owning agency, verification mechanism, permanent vs. point-in-time volatility, and error-correction paths).
  - `registry/concepts/` — Cross-program reconciliation maps comparing how programs define shared concepts (`income`, `household`, `active_benefit_proof`).
  - `registry/tests/` — Executable resident scenario conformance test suites.
  - `registry/bridges/` — Directed Rung 5 (deeming/adjunct) and Rung 6 (automatic/ex parte) legal bridge graph.
- **1 Shared Pure TypeScript Engine (`src/engine/`):** Evaluates JSON Logic rules, resolves `extends:` inheritance and `as_of` dates, and powers both CI conformance gates and compiled static pages.
- **2 Pure Static Outputs (`dist/` on Cloudflare Workers Static Assets — $0 unlimited):**
  1. **Visual-First Human Web App:** 1 decision per screen (≤60 words), 1-Card Action Passes (≤150 words), collapsed `<details>` legal proof drawers, 100% functional without JavaScript, plus progressive client-side `.ics` deadline exports, printable Statutory Cover Slips, and an interactive local Rung 5 Keystone Bridge Explorer.
  2. **Open Static Rule & Conformance API:** `/v1/index.json`, `/v1/schemas/*.json`, `/v1/facts.json`, `/v1/concepts.json`, `/v1/bridges.json`, `/v1/rules/**/*.json`, `/v1/conformance/**/*.json`, and `/llms.txt`.

## Initial Vertical Slice (Oregon Pilot + Federal Floor)

- **Benefits (`/or/benefits/`):** Oregon Health Plan (OHP/Medicaid 2027 renewal & ex parte rights) + SNAP + WIC mandatory adjunct income skip (`7 C.F.R. § 246.7(d)(2)(vi)`).
- **Renters' Housing (`/or/renters/`):** Oregon Landlord-Tenant Act (`ORS Ch. 90`: 10/13-day nonpayment notice, 9.5%/10.0% rent cap, 31-day security deposit clock, safety-sensitive `ORS 90.453` 14-day fee-free lease release), HUD HOTMA Safe Harbor income reuse (`24 C.F.R. § 5.609(c)(3)`), renter weatherization (`10 C.F.R. § 440.22`), and `ORS 21.682` court fee waiver.
- **Courts & ID Records (`/or/id-records/`):** Oregon legal name & ID update + `$0` court fee waiver (`ORS 21.682`) unlocked by active benefit proof.

## Local Build & Full Verification (Node 22)

```bash
npm install
npx playwright install chromium
npm run check
```

Individual gates:
- `npm run build` — validates all JSON Schemas, resolves inheritance, runs executable conformance tests, and compiles static HTML + `/v1/*.json` + `/llms.txt` to `dist/`.
- `npm run test:rules` — runs Vitest unit and conformance suites against compiled rules.
- `npm run test:html` — runs `html-validate` across every generated HTML page.
- `npm run test:simplicity` — enforces visible word-count caps, sentence length, no double negatives, no icon-only interactive controls, and page transfer size (≤50 KB).
- `npm run test:a11y` — runs Playwright + `@axe-core/playwright` (WCAG 2.2 AA + AAA 7:1 contrast, 320px/400% reflow, 200% zoom, text spacing, `forced-colors`, `reduced-motion`, ≥44×44 px targets, keyboard-only E2E, zero-JS E2E, zero cookies/third-party requests, and contextual Quick Exit scoping).

## Automated Source Watchers (Offline GitHub Actions — $0)

`npm run watch:sources` checks three free branches without ever touching live user traffic:
1. **Compiled Federal Law & Rules:** OLRC U.S. Code (`uscode.house.gov`), eCFR v1 API, and Federal Register API (no key needed).
2. **Federal & 50-State Bills:** LegiScan API (optional `LEGISCAN_API_KEY` secret — free public tier).
3. **Active Litigation & Stays:** CourtListener REST API v4.7 (optional `COURTLISTENER_API_TOKEN` secret — free tier).

## Licensing

- **Code, engine, compiler, and scripts:** [MIT License](./LICENSE)
- **Rule registries, schemas, conformance tests, and UI copy:** [CC BY 4.0](./LICENSE-CONTENT.md)
