# How a Question Is Routed

When a user enters one everyday sentence into the single home box (`"I live in Salt Lake, was born in Idaho, and need to fix my ID and birth certificate"`), CivicDesk runs a strict pipeline from raw input to an ordered Route Pass.

## Step 1: Redact personal identifiers before leaving the edge

`PiiScrubber.scrub()` ([pii_scrubber.dart](../packages/civicdesk_decide/lib/src/pii_scrubber.dart)) cleans the text before anything touches Gemini or internal matching:

- Caps raw normalized input at 400 characters while allowing placeholder expansion up to 520 characters so the final words of a question are never cut off.
- Replaces email addresses (`[email removed]`), phone numbers (`[phone removed]`), Social Security numbers (`[id removed]`), PO Boxes, ordinal/named street addresses, and Utah grid coordinates (`[address removed]`), numeric/ISO/written/month-day calendar dates (`[date removed]`), capitalized self-introduced names after `"my name is"` (`my name is [name removed]`), and multi-segment court docket numbers or 5+ digit numbers (`[case number removed]` / `[number removed]`).
- Preserves meaningful routing clues intact (`circuit court`, `"1 way street"`, `DS-5504`, `SS-5`, city/state names, life events, document names, overwhelm signals).

## Step 2: Populate the 19-signal `DecisionVector`

If D1 `SpendGuard` permits a request (`day < $0.25` and `month < $3.00`) and the D1 read succeeds, `Decision2Client` evaluates the 19 questions defined in [decision2_schema.dart](../packages/civicdesk_decide/lib/src/decision2_schema.dart) in a single `POST /v1beta/decisions` request:

- `residence_state` and `birth_state` (`choice`: `utah`, `idaho`, `montana`, `wyoming`, `other`, `unclear`)
- `language` (`choice`: `english`, `spanish`, `other`)
- `immediate_danger` (`choice`: `none`, `physical_danger`, `self_harm`)
- `about_child` (`noul` `[0, 1]`)
- Six parallel goal probabilities (`noul` `[0, 1]`): `goal_legal_name`, `goal_license_id`, `goal_birth_cert`, `goal_ssn`, `goal_passport`, `goal_protective_order`
- Four completion flags (`noul` `[0, 1]`): `done_court_order`, `done_divorce_decree`, `done_ssn_update`, `done_marriage_cert`
- Three friction flags (`noul` `[0, 1]`): `fee_barrier`, `privacy_pub_fear`, `missing_docs_barrier`
- `overwhelm_signal` (`score` criteria `0`, `1`, `2`)

Every live Decision 2 reply also runs through `PlainDartMatcher` as a deterministic safety backstop (`DecisionVector.withSafetyBackstop`), taking the maximum danger, self-harm, and protective-order scores so a missed model signal cannot suppress crisis support. If Gemini fails, times out at 8 seconds, omits or invalidates `immediate_danger`, returns a safety `block_reason`, is not configured, D1 fails closed, or `SpendGuard` pauses Gemini, `PlainDartMatcher` produces the exact same `DecisionVector` locally using contraction/apostrophe/accent normalization, English and Spanish safety phrase checks, and exact/curated matching for dyslexia-prone terms.

## Step 3: Deterministic `RouteAssembler` rules

`RouteAssembler` ([route_assembler.dart](../packages/civicdesk_decide/lib/src/route_assembler.dart)) owns every ordering and branching rule. The AI never orders steps or picks URLs.

1. **Safety and crisis override first:** If `immediate_danger >= 0.20`, `selfHarmCrisis >= 0.20`, `goal_protective_order >= 0.60`, or `PromptFeedback.block_reason` triggers fail-safe, ignore routine paperwork completely. Self-harm queries route first to the 988 Suicide and Crisis Lifeline (`routes/us/crisis-lifeline-988.json`); physical danger or protective-order queries route to national hotline support (`routes/us/national-safety-support.json`) when state is unclear or to Utah protective order support (`routes/ut/protective-order-safety.json`) when Utah is confirmed. Every safety page leads with `tel:911`, tappable `tel:`/`sms:`/`https://` channels, and a quick-exit browser-history note.
2. **State disambiguation (`StateChoiceResolution`):** If no residence state meets `>= 0.80`, render **Where should we start?** with zero pre-checked radios (`ut`, `id`, and `other`: `"My state is not listed"`). CivicDesk never defaults silently to Utah.
3. **Out-of-scope handling (`OutOfScopeResolution`):** When a state is outside Utah and the Idaho birth-record preview (such as Oregon or `other`), or an Idaho resident seeks a birth certificate amendment without an existing court order, explain coverage honestly, offer any applicable federal or optional Idaho birth card, and link to USA.gov (`https://www.usa.gov/state-governments`).
4. **One-tap court order tiebreaker:** When a user wants an ID or birth certificate update and `done_court_order` is uncertain (`0.20 <= done_court_order < 0.70`) without a divorce decree or marriage certificate, pause briefly with a follow-up asking if a judge has already signed a court order or divorce decree.
5. **Topological dependency resolution and cognitive shaping:**
   - Marriage certificate paths (`done_marriage_cert >= 0.70`) skip court petitions cleanly and start at Social Security -> driver license -> passport; lost Utah birth certificate queries without a name-change goal likewise skip the `$375` court petition.
   - Federal updates (`us/social-security-name-update`) precede state DLD (`ut/driver-license-name-update`); unmapped out-of-state birth requests set `unmappedBirthState` notice rather than guessing Utah records.
   - Step 1 sits cleanly inside the main editorial `.panel`; all downstream steps wait calmly in exact order below an Editorial hairline divider (`.directory-list`).
   - Triggered friction flags (`>= 0.60`) open and highlight the matching `<details class="drawer is-highlighted" open>` card. When Spanish is detected (`language == 'spanish'` with confidence `>= 0.70`), dynamic results also show a Spanish phone/text support banner.

## Step 4: Stateless `/resolve` follow-ups

When a user answers the state picker or tiebreaker, the form carries a compact base64url `vec` token containing quantized probabilities and state codes, zero raw question text. `POST /resolve` passes through the same rate limiter, decodes the vector, updates the tapped field (or returns a 400 validation notice if `step=tiebreak` is blank or percent-encoding is invalid), and runs `RouteAssembler` without making a second Gemini call. `GET /ask` and `GET /resolve` render the calm front door rather than storing answers in URLs.

See [Decisions API and budget](../docs/decisions-api-and-budget.md).
