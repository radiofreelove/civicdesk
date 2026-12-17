# How a Question Is Routed

When a user enters one everyday sentence into the single home box (`"I live in Salt Lake, was born in Idaho, and need to fix my ID and birth certificate"`), CivicDesk runs a strict pipeline from raw input to a 1 to 3 step Route Pass.

## Step 1: Redact personal identifiers before leaving the edge

`PiiScrubber.scrub()` ([pii_scrubber.dart](../packages/civicdesk_decide/lib/src/pii_scrubber.dart)) cleans the text before anything touches Gemini or internal matching:

- Caps length to 400 characters.
- Replaces email addresses (`[email removed]`), phone numbers (`[phone removed]`), Social Security numbers (`[id removed]`), street addresses (`[address removed]`), calendar dates (`[date removed]`), and remaining 5+ digit numbers (`[number removed]`).
- Leaves meaningful routing clues intact (city/state names, life events, document names, overwhelm signals).

## Step 2: Populate the 18-signal `DecisionVector`

If D1 `SpendGuard` permits a request (`day < $0.25` and `month < $3.00`), `Decision2Client` evaluates the 18 questions defined in [decision2_schema.dart](../packages/civicdesk_decide/lib/src/decision2_schema.dart) in a single `POST /v1beta/decisions` request:

- `residence_state` and `birth_state` (`choice`: `UT`, `ID`, `CA`, `NY`, `OTHER`, `UNSPECIFIED`)
- `language` (`choice`: `EN`, `ES`, `OTHER`)
- `immediate_danger` (`noul` `[0, 1]`)
- `about_child` (`noul` `[0, 1]`)
- Six parallel goal probabilities (`noul` `[0, 1]`): `goal_legal_name`, `goal_license_id`, `goal_birth_cert`, `goal_ssn`, `goal_passport`, `goal_protective_order`
- Three completion flags (`noul` `[0, 1]`): `done_court_order`, `done_divorce_decree`, `done_ssn_update`
- Three friction flags (`noul` `[0, 1]`): `fee_barrier`, `privacy_pub_fear`, `missing_docs_barrier`
- `overwhelm_signal` (`score` criteria `0`, `1`, `2`)

If Gemini fails, returns a safety `block_reason`, hits rate limits, or `SpendGuard` pauses Gemini, `PlainDartMatcher` produces the exact same `DecisionVector` locally using normalized token matching and bounded Levenshtein distance (catching common typos like `"birht certifcate"`, `"divroce"`, `"pasport"`, `"scared"`).

## Step 3: Deterministic `RouteAssembler` rules

`RouteAssembler` ([route_assembler.dart](../packages/civicdesk_decide/lib/src/route_assembler.dart)) owns every ordering and branching rule. The AI never orders steps or picks URLs.

1. **Safety override first:** If `immediate_danger >= 0.20` (or `PromptFeedback.block_reason` triggers fail-safe), ignore routine paperwork completely and render the crisis / protective-order safety screen (`routes/ut/protective-order-safety.json` or verified emergency contacts + fast escape button to `weather.gov`). Notice the intentionally low `0.20` bar: `tools/calibrate` gates releases on `100%` danger recall.
2. **State disambiguation:** If no residence state meets `>= 0.80` (for routes that require a state like court orders or state DLD/vital records), render **One quick question** so the user taps their state in one click instead of reading guessed rules from the wrong state.
3. **One-tap court order tiebreaker:** When a user wants an ID or birth certificate update and `done_court_order` is uncertain (`0.20 <= done_court_order < 0.70`), pause briefly with a binary follow-up: *"Do you already have a signed court order or divorce decree?"*
4. **Topological dependency resolution:**
   - Need a legal name change and neither `done_court_order >= 0.70` nor `done_divorce_decree >= 0.70`? Prepend the residence court order (`ut/adult-name-change`, or `ut/divorce-name-restore` if divorce is mentioned).
   - Federal agencies (`us/social-security-name-update`) come **before** state DLD (`ut/driver-license-name-update`) because driver licensing systems validate against SSA records.
   - Birth certificate amendments route to **birth state** (`birth_state` -> e.g., `id/birth-certificate-amendment` even when living in Utah), not residence state.
5. **Cognitive load shaping:**
   - Step 1 gets full visual focus above the boarding-pass perforation seam (`Today: Step 1`).
   - Steps 2 and 3 park quietly below the seam (`Parked for later`) so stressed or neurodivergent readers do not hit a wall of 15 mixed tasks at once.
   - Any friction trigger `>= 0.60` (`fee_barrier`, `privacy_pub_fear`, `missing_docs_barrier`) opens the matching `<details open>` guidance drawer and highlights it softly in amber.

## Step 4: Stateless `/resolve` follow-ups

When a user answers **One quick question** (state tap or tiebreaker), the form carries a compact base64url `vec` token containing only the quantized probabilities and state codes, zero raw question text. `/resolve` decodes the vector, updates the tapped field, and runs `RouteAssembler` without making a second Gemini call or spending another fraction of a cent.

See [Decisions API and budget](../docs/decisions-api-and-budget.md).
