# 0003: Center on Gemini Decision 2 and forbid visitor-facing LLM text

Date: 2026-12-17
Status: Accepted

## Context

Sending visitor legal or civic questions to a text-generation model risks hallucinated court procedures, unverified statutory advice, and higher token costs.

## Decision

At the front door (`POST /ask`), CivicDesk calls only `gemini-decision-2` (`POST /v1beta/decisions`) with 18 independent questions (`choice`, `noul`, `score`) returning probabilities and zero output tokens. `RouteAssembler` maps those probabilities strictly to pre-written, human-approved cards in `routes/`, presenting Step 1 today and parking dependent steps below a perforation seam.

## Consequences

- Decision 2 requires a paid-tier key (`$0.10 / 1M` input tokens) and `v1beta`.
- Any ambiguity in court-order status or state renders a one-tap HTML radio follow-up carrying quantized probabilities via `POST /resolve` with zero second AI calls.
- When `GEMINI_API_KEY` is absent or budget caps pause AI, `PlainDartMatcher` provides seamless offline fallback.
