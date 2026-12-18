# Why Zero Generative Text

If you show generative LLM output directly to someone dealing with a protective order, crisis helpline, court filing deadline, or vital records amendment, you have built a hallucination risk into a high-stakes workflow. Asking a chat model to "only cite verified links" or wrapping a prompt in disclaimers does not stop invented phone numbers, wrong filing fees, or subtle unauthorized legal advice.

CivicDesk removes text generation from the visitor path completely.

## What `gemini-decision-2` actually returns

When a visitor submits a question on `POST /ask`, the Cloudflare Worker sends one request to Google's Decisions API (`POST /v1beta/decisions`) using model `gemini-decision-2` (config pinned in [gemini_models.json](../config/gemini_models.json)).

Unlike `generateContent`, the Decisions API has **no text output decoder** on the hot path:

- **Input:** a fixed prompt framing the visitor's scrubbed text plus 19 pre-declared classification questions.
- **Output:** 19 typed numerical answers (`noul`, `choice`, or `score`) with calibrated confidence scores.
- **Generated tokens:** `0`.
- **Unit cost:** `$0.10` per 1,000,000 input tokens, `$0.00` output.

Every single sentence, fee estimate, address, phone number, TTY/SMS line, email, form number, and `https://` official link on the resulting Route Pass or safety page comes strictly from static JSON files under `routes/` that passed schema validation, SHA-256 link checks, and the 9 UK Home Office rules in [civicdesk_rules](../packages/civicdesk_rules/lib/src/rules.dart).

## Why parallel numerical questions beat a top-1 intent classifier

Visitors rarely arrive with one clean keyword. Real questions look like:

> "I live in Salt Lake, was born in Idaho, already have my divorce decree, and feel overwhelmed fixing my driver license and birth certificate with no money for fees."

A traditional single-label classifier has to pick one winner (`driver_license` OR `birth_certificate`) and throws away context. Evaluating 19 questions in one Decision 2 call yields simultaneous scores for:

1. **Geography split:** `residence_state` (`utah` -> `0.94`) separate from `birth_state` (`idaho` -> `0.91`), plus `other` for honest out-of-scope routing.
2. **Urgent danger distinction:** `immediate_danger` (`choice`: `none`, `physical_danger`, `self_harm`) and `goal_protective_order` distinguish physical domestic violence safety (`us_national_safety_support` / `ut_protective_order_safety`) from mental health crisis (`us_crisis_lifeline_988`).
3. **Parallel goals:** `goal_license_id`, `goal_birth_cert`, `goal_ssn`, `goal_passport` each scored independently on `[0.0, 1.0]`.
4. **Already finished work:** `done_court_order`, `done_divorce_decree`, `done_ssn_update`, `done_marriage_cert` skip steps you do not need to repeat, or trigger a one-tap confirmation question when uncertain (`0.20 <= done_court_order < 0.70`).
5. **Friction and cognitive load:** `fee_barrier`, `privacy_pub_fear`, and `missing_docs_barrier` auto-open matching `<details>` guidance drawers, while `overwhelm_signal` displays the calm reassurance banner without injecting patronizing AI chat filler.

## What happens when Gemini is off, capped, or unavailable

Because routing depends only on the 19 numerical signals in `DecisionVector`, CivicDesk does not break when the API key is missing, D1 fails closed, a request hits the 8-second timeout, or `SpendGuard` pauses Gemini at `$0.25/day` or `$3.00/month`.

The Worker swaps in `PlainDartMatcher` (`packages/civicdesk_match/lib/src/matcher.dart`), a zero-cost deterministic scorer using normalized tokenization and bounded edit distance to populate the exact same `DecisionVector` struct with explicit `FallbackReason` notices (`budgetCap` vs `unavailable`).

## Where AI helps off the visitor path (optional)

Even in the back-office [watch pipeline](../docs/back-office-watch.md), the primary checks use `gemini-decision-2` binary/calibrated assertions against fetched `.gov` pages and PDFs when their SHA-256 hash changes. Optional `gemini-3.5-flash-lite` draft hints can exist only in CI pull request diffs reviewed by a human, never served unreviewed to visitors.

See [Architecture at a glance](Architecture-at-a-glance.md) and [Decisions API and budget](../docs/decisions-api-and-budget.md) for field-by-field mappings.
