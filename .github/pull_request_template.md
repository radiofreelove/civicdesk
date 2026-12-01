## Summary

<!-- Briefly describe what changed and why. -->

## Human Legal & Safety Verification Checklist

- [ ] **Dated primary sources (`AGENTS.md` §1):** Every added or modified criterion/bridge cites a primary `.gov`, `.state.or.us`, or court URL (`source_url`) and updates `source_retrieved` (`YYYY-MM-DD`).
- [ ] **Accurate `decision_mode` & `discretion`:** Distinguished `rule_bound`, `judgment_bound` (e.g., discretionary waivers/deferrals under ORS 21.682), `in_court`, and `local_varies`, with `discretion` bounds populated wherever non-automatic.
- [ ] **Proof floor vs. oververification:** `legally_sufficient` states the minimum legal proof; `common_oververification` names only extra documents, fees, or demands wrongly requested (general rules/tips placed in `rule_guardrail`).
- [ ] **Temporal & inheritance integrity:** Verified `effective_from` / `effective_to` dates and `extends:` / `replaces:` behavior.
- [ ] **Semantic conformance tests (`registry/tests/`):** Added or updated scenarios asserting `matched_criteria_ids`, `clock_days`, `step_decision_modes`, `required_proof_ids` / `any_of_proof_groups`, and negative `must_not_unlock_bridge_ids`.
- [ ] **Safety & privacy check (if touching `safety_sensitive: true`):** Confirmed neutral slug/title, sticky Quick Exit (`data-cd-exit`, `ev.repeat` guard, body blanking), `Cache-Control: no-store` in `dist/_headers`, zero URL/history leakage, and public-GitHub warning on mismatch links.
- [ ] **Zero-cost static & no-JS floor (`AGENTS.md` §2–3):** Zero client-side legal logic, zero cookies/analytics/third-party requests, full no-JavaScript baseline, Layer 0 ≤60 words / Layer 1 ≤150 words, and ≤50 KB wire transfer.

## Verification Output (`npx tsc --noEmit && npm run check`)

```text
<!-- Paste output of npx tsc --noEmit && npm run check here -->
```
