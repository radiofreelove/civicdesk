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
- **1 Shared Pure TypeScript Engine (`src/engine/`):** Evaluates JSON Logic rules, resolves `extends:` / `replaces:` inheritance and temporal validity, prunes `show_if` triage trees, pre-renders static `/bridges/<proof>/` views, and powers CI conformance gates.
- **2 Pure Static Outputs (`dist/` on Cloudflare Workers Static Assets — `$0` unlimited):**
  1. **Visual-First Human Web App:** 1 decision per screen (≤60 words), 1-Card Action Passes (≤150 words), collapsed `<details>` legal proof drawers, **100% functional without JavaScript** (including pre-rendered `/bridges/<proof>/` filter routes and `<details>` safety branches), plus progressive client-side RFC 5545 `.ics` deadline exports and printable Statutory Cover Slips.
  2. **Open Static Rule & Conformance API:** `/v1/index.json`, `/v1/inputs.json`, `/v1/schemas/*.json`, `/v1/facts.json`, `/v1/concepts.json`, `/v1/bridges.json`, `/v1/rules/*.json`, `/v1/conformance.json`, `/v1/conformance/*.json`, and `/llms.txt`.

## Initial Vertical Slice (Oregon Pilot + Federal Floor)

- **Benefits (`/or/benefits/`):** Oregon Health Plan (OHP/Medicaid electronic-first renewal, 19–64 community-engagement exemptions, and dual 10-day continued-coverage / 90-day fair-hearing clocks under `OAR 410-200-0145` & `42 C.F.R. §§ 431.230–.231`), SNAP, and WIC mandatory income skip (`7 C.F.R. § 246.7(d)(2)(vi)`).
- **Renters' Housing (`/or/renters/` & `/or/lease-options/`):** Oregon Landlord-Tenant Act (`ORS Ch. 90`: 10/13-day nonpayment notice + 3-day mail rule, 2026 9.5% / 2027 10.0% rent cap, 31-day security deposit clock, and separate neutral-URL `ORS 90.453` 14-day lease release vs. `ORS 90.459` lock change), 211/OHCS rent & LIHEAP utility assistance, HUD HOTMA Safe Harbor (`24 C.F.R. § 5.609(c)(3)`), renter weatherization (`10 C.F.R. § 440.22`), and `ORS 21.682` discretionary court fee waiver/deferral requests.
- **Courts & ID Records (`/or/id-records/`):** Multi-task Oregon name & sex-marker roadmap (Circuit Court petition `ORS 33.410 / 33.460` + `ORS 21.682` fee waiver/deferral request → Social Security `Form SS-5` → Oregon DMV `OAR 735-062-0014 / 0013` → optional Passport & birth record updates).

## Local Build & Full Verification (Node 22)

```bash
npm install
npx playwright install chromium
npx tsc --noEmit
npm run check
```

Individual gates:
- `npm run build` — validates JSON Schemas, enforces Question Protocol & oververification linters, runs all 34+ executable conformance scenarios, and compiles static HTML + content-hashed assets + `/v1/*.json` + `/llms.txt` to `dist/`.
- `npm run test:rules` — runs Vitest unit, temporal, inheritance, linter, and conformance suites.
- `npm run test:html` — runs `html-validate` across every generated HTML page.
- `npm run test:simplicity` — enforces visible word-count caps (Layer 0 ≤60, Layer 1 ≤150 including safety branches, question headings ≤12, choice titles ≤4, step labels ≤15), no double negatives, no icon-only controls, Quick Exit scoping, and ≤50 KB wire transfer size.
- `npm run test:a11y` — runs Playwright + `@axe-core/playwright` across 100% of generated routes (WCAG 2.2 AA + AAA 7:1 contrast, 320px/400% reflow, text spacing, `forced-colors` border-style preservation, print visibility, Quick Exit `ev.repeat` & blanking behavior, keyboard-only zero-occlusion navigation, full no-JS E2E including `/bridges/`, security headers, and zero cookies/third-party requests).

## Automated Source Watchers (Offline GitHub Actions — `$0`)

`npm run watch:sources` checks registry citations and staleness twice weekly on GitHub Actions without touching live user traffic:
1. **Citation Hash & Staleness Sweep:** Hashes primary federal (`ecfr.gov`, `uscode.house.gov`, `federalregister.gov`) and Oregon (`oregonlegislature.gov`, `secure.sos.state.or.us`, `oregon.gov`) URLs cited in `registry/`, flags `source_retrieved` dates older than 90 days, and opens/updates a `policy-radar` issue when drift is detected.
2. **Federal & State Bills:** LegiScan API (optional `LEGISCAN_API_KEY` secret — free public tier).
3. **Active Litigation:** CourtListener REST API v4.7 (optional `COURTLISTENER_API_TOKEN` secret — free tier).

## Licensing

- **Code, engine, compiler, and scripts:** [MIT License](./LICENSE)
- **Rule registries, schemas, conformance tests, and UI copy:** [CC BY 4.0](./LICENSE-CONTENT.md)
