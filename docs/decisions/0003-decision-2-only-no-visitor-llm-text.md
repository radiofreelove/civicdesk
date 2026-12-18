# 0003: Center on Gemini Decision 2 and forbid visitor-facing LLM text

Date: 2026-12-18
Status: Accepted

## Context

Sending visitor legal or civic questions to a text-generation model risks hallucinated court procedures, unverified statutory advice, and higher token costs.

## Decision

At the front door (`POST /ask`), CivicDesk calls only `gemini-decision-2` (`POST /v1beta/decisions`) with 19 structured questions (`choice`, `noul`, `score`), including a 3-way `immediate_danger` classification (`none`, `physical_danger`, `self_harm`) and `done_marriage_cert`, returning calibrated probabilities and zero output tokens. `RouteAssembler` maps those probabilities strictly to pre-written, human-approved cards in `routes/`: routing covered requests to Step 1 on the main panel with all dependent steps calmly listed in order below an Editorial hairline divider, routing urgent danger or crisis signals to national 988 / hotline and optional state support first, and returning an honest `OutOfScopeResolution` when a state sits outside Utah and Idaho preview coverage.

## Consequences

- Decision 2 requires a paid-tier key (`$0.10 / 1M` input tokens) and `v1beta`.
- Any ambiguity in court-order status or state renders an un-preselected HTML radio follow-up carrying quantized probabilities via `POST /resolve` with zero second AI calls.
- When `GEMINI_API_KEY` is absent, D1 fails closed, or budget caps pause AI, `PlainDartMatcher` provides seamless offline fallback with transparent notices.
