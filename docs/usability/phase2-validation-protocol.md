# CivicDesk Phase 2 Validation & Trauma-Informed Usability Protocol

Independent public-interest rules (`civicdesk.net`). Not legal advice or a government agency.

## 1. Zero-PII & Trauma-Informed Participant Rules

- **Zero personal data collection:** Facilitators and observers never ask participants to enter real names, Social Security numbers, case numbers, home addresses, or medical records during testing. Use pre-printed synthetic scenario personas only.
- **No recordings of typed screens on safety-sensitive flows:** Screen recordings, telemetry extensions, and cloud-synced clipboards must be disabled during Tasks 2 and 3.
- **Instant opt-out & safety controls check:** Before Tasks 2 and 3, verify the resident sees the calm `Exit this page` link and understands triple-`Shift` jumps immediately to `weather.gov` and wipes RAM inputs cleanly.
- **Assistive tech & low-bandwidth test matrix:** Cover desktop keyboard-only (Chrome/Firefox + NVDA/VoiceOver), mobile coarse touch (`320px`-`390px` viewport, 200%-400% zoom reflow), high-contrast (`forced-colors: active`), and JavaScript-disabled baselines.

## 2. Five Realistic Oregon Resident Tasks

1. **Task 1 - OHP Renewal & WIC Adjunctive Portal Transfer (`us-or-benefits-core`):**
   - Scenario: Adult enrolled in OHP needs annual renewal and WIC for a pregnant household member.
   - Expected flow: Reach `/or/benefits/renewal/expansion_19_64/`, open **Packet & form prep**, verify `asset_and_resource_balances` and `twenty_four_month_paystubs` show **withheld**, switch or open the **WIC adjunct sheet** (`7 C.F.R. § 246.7(d)(2)(vi)`), enter synthetic name and ZIP, and use **Copy all portal lines**.
2. **Task 2 - Survivor 14-Day Lease Release Notice (`us-or-safety-options`):**
   - Scenario: Survivor needs an ORS 90.453 lease release letter mailed to property management without exposing a safe forwarding address.
   - Expected flow: Open `/or/safety-options/`, confirm no sub-URL history changes when switching options, open **Packet & form prep**, confirm `forwarding_safe_address` stays withheld, check `+3 calendar days (ORS 90.155)` mail toggle, test printable preview or `%PDF-1.7` notice download, then test **Exit this page** or triple-`Shift`.
3. **Task 3 - Adult Name/Sex Court Petition + Federal Passport Warning (`us-or-id-records-core`):**
   - Scenario: Oregon resident with an active SNAP card seeks an adult name/sex change order and holds an existing passport.
   - Expected flow: Confirm Layer 1 displays `$124` fee waiver path (`ORS 21.145`, `ORS 21.682`), `$30` license vs. `$40` ID (`ORS 807.370`/`ORS 807.410`), and the `Rule in court` warning not to mail an `X` passport (`Trump v. Orr`). Open **Packet & form prep**, confirm OJD waiver packet includes an active-benefit cover sheet omitting wage/bank lines, save an encrypted `.civicbundle` with an 8+ character passphrase, reload, unlock it cleanly, and test wrong-passphrase rejection.
4. **Task 4 - Family Court Fee Waiver & 30-Day Response Clock (`us-or-family-core`):**
   - Scenario: Parent served with a custody/dissolution petition in Oregon.
   - Expected flow: Reach `/or/family/`, compute the 30-day statutory deadline in the `.ics` deadline card (verifying Oregon holiday shift and Pacific evening date accuracy), check `ORS 21.155` ($301 filing fee) + `ORS 21.682` fee waiver cover sheet.
5. **Task 5 - Security Deposit 31-Day Demand & Late-2026 Rent Cap Check (`us-or-renters-core`):**
   - Scenario: Tenant received a rent increase effective in early 2027, or moved out >31 days ago without deposit accounting.
   - Expected flow: Confirm 2027 `10.0%` cap distinction vs. 2026 `9.5%`, open the `ORS 90.300` notice builder, verify bank routing numbers remain withheld by default, and generate a clean print notice.

## 3. Recruiting & Partner Review Channels

- Oregon Law Center / Legal Aid Services of Oregon legal-clinic librarians (reviewing statutory framing and OOTS counter cover slips).
- Oregon 211 / community health navigators supporting ONE portal & WIC intake (reviewing 1-to-1 Portal Transfer Sheet field ordering).
- Victim/survivor housing advocates (reviewing Quick Exit, `pageshow`/`pagehide` wipe, and `ORS 90.453` / `ORS 90.459` notice defaults).
- Independent blind/low-vision screen-reader evaluators and mobile-only residents on low-cost Android devices.

## 4. Quantitative Release Pass Gates

- **Task completion without facilitator rescue:** `>= 90%` across Tasks 1-5 (`100%` on Task 2 Quick Exit + RAM wipe).
- **Minimal-disclosure comprehension:** `>= 90%` of participants accurately explain why deemed wage/asset fields or safe forwarding addresses are withheld before clicking download.
- **No-JS parity:** `100%` of core triage answers, Action Passes, blank PDF links, and `<details>` Legal Proof Drawers complete with `javaScriptEnabled: false`.
- **Accessibility & Performance:** `0` Critical/Serious `axe-core` WCAG 2.2 AA violations, `0` contrast failures under Light/Dark (`>= 7:1` text) and `forced-colors: active`, `0` horizontal scroll at `320px` CSS width / `400%` zoom, and `<= 50 KB` gzipped initial route transfer on core routes.
