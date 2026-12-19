# Decisions API and budget

## Why Gemini Decision 2 (`gemini-decision-2`)

Google's Decisions API (`POST /v1beta/decisions`) evaluates 1 to 1,000 structured questions (`noul`, `choice`, `score`) against one shared input in a single pass, returning calibrated probabilities and zero output tokens (`$0.10` per million input tokens, `$0.00` output).

Using `gemini-decision-2` instead of chat or `generateContent` JSON prompts eliminates two failure modes at once:

1. **Zero text leakage:** `gemini-decision-2` cannot generate prose. It returns numbers only.
2. **Parallel non-exclusive routing:** A visitor asking *"I live in Salt Lake, was born in Boise, and am overwhelmed fixing my license and birth certificate with no money for fees"* triggers multiple parallel goals and barriers that a single top-1 classifier would split artificially.

## The 19 front-door questions (1 call)

Defined in `packages/civicdesk_decide/lib/src/decision2_schema.dart`:

| Group | Questions | Type | How deterministic code uses it |
| --- | --- | --- | --- |
| Geography | `residence_state`, `birth_state` | `choice` (6 buckets) | Separates where you live (court, DLD) from where you were born (vital records); asks state picker below `0.80` (with `My state is not listed` routing to `OutOfScopeResolution`) |
| Language | `language` | `choice` (3 buckets) | Identifies Spanish or other non-English input (drives Spanish phone/text support notice at confidence `>= 0.70`) |
| Safety and minor scope | `immediate_danger` (`choice`: `none`, `physical_danger`, `self_harm`), `about_child` (`noul`) | `choice` / `noul` | Any danger or self-harm probability `>= 0.20` (or `goal_protective_order >= 0.60`) jumps immediately to the safety or 988 Lifeline screen; `about_child >= 0.70` adds parent guidance |
| Parallel goals | `goal_legal_name`, `goal_license_id`, `goal_birth_cert`, `goal_ssn`, `goal_passport`, `goal_protective_order` | `noul` `[0, 1]` | Each goal `>= 0.60` enters the dependency graph without cannibalizing sibling goals |
| Already completed | `done_court_order`, `done_divorce_decree`, `done_ssn_update`, `done_marriage_cert` | `noul` `[0, 1]` | Skips finished steps; `done_marriage_cert >= 0.70` skips court petitions and starts at Social Security -> DLD -> Passport; `0.20 <= done_court_order < 0.70` triggers the 1-tap tiebreaker |
| Friction triggers | `fee_barrier`, `privacy_pub_fear`, `missing_docs_barrier` | `noul` `[0, 1]` | Signals `>= 0.60` auto-open and highlight the matching `<details>` guidance drawer |
| Cognitive load | `overwhelm_signal` | `score` (0, 1, 2) | Expected score `>= 0.70` displays the calm reassurance banner |

All resulting dependency steps appear on the Route Pass in order (Step 1 on the main panel plus all remaining steps parked below it without an artificial 3-step truncation cap).

### Gemini Decision 2 migration rules observed

Per `aistudio.google.com/docs/decisions-api`:

- `noul` spans the full `[0.0, 1.0]` interval (no `[0.01, 0.99]` bounds assumptions from `gemini-decision-1`).
- `ScoreQuestion` criteria are 0-based arrays (`0`, `1`, `2`), and `ScoreAnswer.score` is the probability-weighted expected value (`[0.0, 2.0]`), paired with clustering `confidence`.
- `PromptFeedback.block_reason` triggers fail-safe routing to the safety screen rather than crashing.
- Token usage readers accept `usage.total_input_tokens`, camelCase `usage.totalInputTokens`, and `usageMetadata.promptTokenCount` before falling back to worst-case byte estimates.

## Integer micro-dollar spend guard

All money arithmetic in `packages/civicdesk_decide/lib/src/spend_guard.dart` uses integer micro-dollars (`1 USD = 1,000,000` micros).

- Pre-flight worst-case tokens: `ceil(utf8Bytes / 3)`.
- Pre-flight cost: `ceil(tokens * 100_000 / 1_000_000)`. For a ~4,800-byte request (~1,600 worst-case tokens), pre-flight reserve is `160` micro-dollars (`$0.00016`).
- **Four code and provider layers inside the `$5.00` AI Studio cap:**
  1. `$0.25/day` (`250,000` micros) front-door daily cap prevents a single spike day from burning the month.
  2. `$3.00/month` (`3,000,000` micros) soft pause routes `/ask` smoothly to `PlainDartMatcher` (`$0.00`) with a budget-cap notice, preserving `$1.00` for weekly watch jobs.
  3. `$4.00/month` (`4,000,000` micros) hard stop blocks all Gemini calls until UTC month rollover.
  4. D1 read failures fail closed immediately (`FallbackReason.unavailable`), preventing uncounted API usage.
  5. Calls whose billing outcome is unknown (timeout, network error, 5xx, or a reply missing or invalidating `immediate_danger`) record the pre-flight estimated micro-dollar cost rather than `$0`, while definitive HTTP `4xx` rejections record `0`. Live replies also run through `PlainDartMatcher` via `DecisionVector.withSafetyBackstop` so deterministic safety detection always guards production traffic.
