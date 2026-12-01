# CivicDesk Public Charter (Clean-Slate Reboot)

CivicDesk (`civicdesk.net`) is an independent, non-partisan public-interest project. It is **not** run or endorsed by any government agency or court, and it does **not** provide legal advice.

## Why We Rebuilt From Scratch

In November 2026, we retired every file, design asset, and prose guide from the original CivicDesk site and started over in a clean repository grounded in Marina Nitze and Amira Boland's Searchlight Institute blueprint, [*Integrated Benefits: Our Vision for America.gov*](https://www.searchlightinstitute.org/research/integrated-benefits-our-vision-for-america-gov/) (October 30, 2026).

Thirty years of government "one-stop shop" websites proved that prettier front doors (Rungs 1–4) do not fix broken eligibility rules, agency silos, or post-application churn. Real improvement requires four foundational public goods—three of which independent public-interest projects can build in the open today:

1. **Machine-readable criteria across authority layers (`registry/rules/`):** Every rule cites its dated primary `.gov`, `.state.or.us`, or court source, effective dates, `rule_bound` / `judgment_bound` / `in_court` / `local_varies` discretion bounds, and the gap between **legally sufficient proof** and **common oververification**.
2. **A zero-PII Authoritative Fact Catalog (`registry/facts/`):** Documents which source owns each fact, whether that fact is permanent or point-in-time, and how errors get corrected—holding zero personal data.
3. **Cross-program Reconciliation Maps (`registry/concepts/`):** Places conflicting definitions (such as `income` and `household`) side-by-side across programs so residents, advocates, and lawmakers can see exact deltas.
4. **Executable Conformance Test Suites (`registry/tests/`):** Every rule file ships with realistic resident scenarios asserting matched criteria, deadlines, proofs, fees, discretion modes, and negative boundaries—turning resident/navigator mismatch reports into public drift tests (**algedonic channel**).

## Bridging Into Rungs 5 & 6 Without Centralized PII

Centralized multi-agency databases have repeatedly failed—costing hundreds of millions of dollars while triggering agency turf wars and privacy distrust. CivicDesk flips the integration layer to the **resident's own device** ("Inverted OOTS"):

- **Keystone Proof Reuse & Routing (Rung 5):** Routes residents in shortest-proof order so one existing benefit award (for example, OHP/Medicaid or SNAP) legally skips income re-verification for WIC (`7 C.F.R. § 246.7(d)(2)(vi)`), supports HUD HOTMA Safe Harbor yearly income review where adopted (`24 C.F.R. § 5.609(c)(3)`), or supports an Oregon civil court fee waiver or deferral application (`ORS 21.682`).
- **Printable Legal Cover Slips:** Gives residents a 1-page citation slip with fill-in lines to attach to existing proof when a front-line desk asks for extra paperwork not required by law.
- **Local-First Proactive Triggers (Rung 6):** Generates RFC 5545 `.ics` calendar alarms locally for statutory renewal, cure, and appeal deadlines—and flags when law already requires an agency to check electronic records first (`42 C.F.R. § 435.916`).
- **Open Machine Surface:** Publishes static `/v1/*.json` rule bundles, input vocabularies (`/v1/inputs.json`), JSON Schemas, downloadable conformance tests (`/v1/conformance.json`), and `/llms.txt` so any AI assistant, legal-aid clinic, or public agency can evaluate the exact same tested rules.

## Non-Negotiable Public Guarantees

- **Zero server PII & shared-computer safety:** Zero cookies, zero analytics, zero third-party network requests, `Referrer-Policy: no-referrer`, `Strict-Transport-Security`, and `100%` Cloudflare Workers Static Assets hosting.
- **Radical simplicity & accessibility:** Strict automated budgets (Layer 0 ≤60 words, Layer 1 ≤150 words, question headings ≤12 words, choice titles ≤4 words, step labels ≤15 words, and ≤50 KB wire page transfer), full no-JavaScript baseline across all routes including `/bridges/`, WCAG 2.2 Level AA + targeted AAA (≥7:1 text contrast, ≥4.5:1 non-text contrast, ≥44×44 px touch targets, 320px/400% reflow, 0% focus occlusion), and W3C COGA cognitive accessibility.
- **Contextual safety controls:** Neutral naming, `Cache-Control: no-store`, and a sticky `Exit this page` control (`weather.gov` + triple-`Shift` + top skip link + page blanking) appear **strictly** on safety-sensitive routes, never as an alarming banner on neutral pages.
- **Radical transparency:** All code is MIT-licensed; all rules, schemas, and conformance suites are CC BY 4.0.
