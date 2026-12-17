# Glossary

Terms used across CivicDesk code, documentation, and issue triage.

- **Allowed official term:** A legal or government form phrase (such as `"Ex Parte"` or `"Waiver of Court Fees"`) explicitly listed on a Route Card, wrapped in double quotes, and paired with a plain-English explanation in the same paragraph so `civicdesk_rules` accepts it.
- **Calibration lab (`tools/calibrate`):** Offline benchmark suite validating `Decision2` thresholds against labeled scenarios and gating releases on 100% recall for safety/crisis inputs.
- **D1 (`civicdesk-ledger`):** Cloudflare's serverless SQLite database on the Free tier holding only aggregate `month:YYYY-MM` and `day:YYYY-MM-DD` micro-dollar spend counters.
- **Daylight / Night palettes:** The high-contrast Alpine Wayfinding color sets extracted from Google Stitch into [palette.dart](../packages/civicdesk_model/lib/src/palette.dart) and CSS custom properties.
- **Decision 2 (`gemini-decision-2`):** Google's non-generative classification and scoring model (`POST /v1beta/decisions`) returning typed numbers (`noul`, `choice`, `score`) with zero text output tokens.
- **DecisionVector:** Fixed 18-field numerical summary of a visitor's scrubbed question, serializable into a compact base64url `vec` token for stateless `/resolve` follow-ups.
- **Micro-dollar (`micros`):** Integer currency unit equal to one millionth of a US dollar (`$1.00 = 1,000,000` micros), avoiding floating-point drift in spend checks.
- **`noul` question:** Gemini Decisions question type returning a continuous calibrated score on `[0.0, 1.0]`.
- **Perforation seam:** Tactile semicircular ticket cut dividing `Today: Step 1` from `Parked for later` steps on a multi-step Route Pass.
- **PlainDartMatcher (`packages/civicdesk_match`):** Deterministic typo-tolerant scorer producing a `DecisionVector` locally at `$0.00` when Gemini is unset, capped, or unreachable.
- **Route Card (`routes/*.json`):** Version-controlled JSON document describing one government or court task in verified plain language, complete with official `https://` links, non-phone channels, and monitoring assertions.
- **Route Pass:** The ordered 1 to 3 card sequence built by `RouteAssembler` (`Step 1` active today; Steps 2-3 parked quietly below).
- **SpendGuard:** Four-tier budget circuit breaker protecting `$0.25/day`, `$3.00/month` soft fallback, and `$4.00/month` hard stop inside an upstream `$5.00` GCP cap.
- **UiNode AST (`packages/civicdesk_ui`):** Immutable pure-Dart HTML5 node tree rendered by Jaspr at build time and serialized identically by the Cloudflare Worker at runtime.
- **Watch (`tools/watch`):** Weekly GitHub Actions job that SHA-256 hashes official `.gov` sources and runs `gemini-decision-2` assertions only when page or PDF hashes change.
