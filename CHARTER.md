# CivicDesk Public Charter (Clean-Slate Reboot)

CivicDesk (`civicdesk.net`) is an independent, non-partisan public-interest project. It is **not** run or endorsed by any government agency or court, and it does **not** provide legal advice.

## Why We Rebuilt From Scratch

In November 2026, we retired every file, design asset, and prose guide from the original CivicDesk site and started over in a clean repository grounded in Marina Nitze and Amira Boland's Searchlight Institute blueprint, [*Integrated Benefits: Our Vision for America.gov*](https://www.searchlightinstitute.org/research/integrated-benefits-our-vision-for-america-gov/) (October 30, 2026).

Thirty years of government "one-stop shop" websites proved that prettier front doors (Rungs 1–4) do not fix broken eligibility rules, agency silos, or post-application churn. Real improvement requires four foundational public goods—three of which independent public-interest projects can build in the open today:

1. **Machine-readable criteria across authority layers (`registry/rules/`):** Every rule cites its exact source (statute, regulation, guidance, state option, local policy, or observed practice), effective dates, `rule_bound` vs. `judgment_bound` discretion bounds, and the gap between **legally sufficient proof** and **common oververification**.
2. **A zero-PII Authoritative Fact Catalog (`registry/facts/`):** Documents which source owns each fact, whether that fact is permanent or point-in-time, and how errors get corrected—holding zero personal data.
3. **Cross-program Reconciliation Maps (`registry/concepts/`):** Places conflicting definitions (such as "income" or "household") side-by-side across programs so residents, advocates, and lawmakers can see exact deltas.
4. **Executable Conformance Test Suites (`registry/tests/`):** Every rule file ships with realistic resident scenarios that run deterministically on every change, turning resident/navigator mismatch reports into public drift tests (**algedonic channel**).

## Bridging Into Rungs 5 & 6 Without Centralized PII

Centralized multi-agency databases have repeatedly failed—costing hundreds of millions of dollars while triggering agency turf wars and privacy distrust. CivicDesk flips the integration layer to the **resident's own device** ("Inverted OOTS"):

- **Keystone Deeming & Adjunct Routing (Rung 5):** Routes residents in shortest-proof order so one existing benefit award (for example, Medicaid or SNAP) legally skips income re-verification for WIC (`7 C.F.R. § 246.7(d)(2)(vi)`), unlocks HUD HOTMA Safe Harbor recertification (`24 C.F.R. § 5.609(c)(3)`), or waives state court fees (`ORS 21.682`).
- **Printable Legal Cover Slips:** Gives residents a 1-page citation slip to attach to existing proof when a front-line desk asks for extra paperwork not required by law.
- **Local-First Proactive Triggers (Rung 6):** Generates RFC 5545 `.ics` calendar alarms locally for statutory renewal, cure, and appeal deadlines—and flags when law already requires an agency to act automatically (`42 C.F.R. § 435.916` ex parte renewals).
- **Open Machine Surface:** Publishes static `/v1/*.json` rule bundles, JSON Schemas, downloadable conformance tests, and `/llms.txt` so any AI assistant, legal-aid clinic, or public agency can evaluate the exact same tested rules.

## Non-Negotiable Public Guarantees

- **Zero server PII & shared-computer safety:** Zero cookies, zero analytics, zero third-party network requests, `Referrer-Policy: no-referrer`, and `100%` Cloudflare Workers Static Assets hosting.
- **Radical simplicity & accessibility:** Fewest words possible on screen, visual-first 1-Card Action Passes, full no-JavaScript baseline, WCAG 2.2 Level AA + targeted AAA (≥7:1 text contrast, ≥44×44 px touch targets, 320px/400% reflow, 0% focus occlusion), and W3C COGA cognitive accessibility.
- **Contextual safety controls:** A calm `Exit this page` control (`weather.gov` + triple-`Shift`) appears **strictly** on safety-sensitive routes (such as domestic-violence lease release under `ORS 90.453`), never as an alarming banner on neutral pages.
- **Radical transparency:** All code is MIT-licensed; all rules, schemas, and conformance suites are CC BY 4.0.
