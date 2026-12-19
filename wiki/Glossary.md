# Glossary

Terms used across CivicDesk code, documentation, and issue triage.

- **Allowed official term:** A legal or government form phrase (such as `"Ex Parte"` or `"Waiver of Court Fees"`) explicitly listed on a Route Card, wrapped in double quotes, and paired with a plain-English explanation in the same paragraph so `civicdesk_rules` accepts it.
- **Calibration lab (`tools/calibrate`):** Benchmark suite of 69 labeled scenarios gating CI on 100% safety recall using `PlainDartMatcher` offline, with an optional `--live` mode that tests `gemini-decision-2` paired with the deterministic safety backstop.
- **CivicDesk Editorial System:** The high-contrast daylight and night color palettes, self-hosted Gelasio/Lato/Red Hat Mono fonts, and `1px` hairline layout exported from Google Stitch into [palette.dart](../packages/civicdesk_model/lib/src/palette.dart) and [styles.css](../site/web/styles.css).
- **D1 (`civicdesk-ledger`):** Cloudflare's serverless SQLite database on the Free tier holding only aggregate `month:YYYY-MM` and `day:YYYY-MM-DD` micro-dollar spend counters.
- **Decision 2 (`gemini-decision-2`):** Google's non-generative classification and scoring model (`POST /v1beta/decisions`) returning typed numbers (`noul`, `choice`, `score`) with zero text output tokens.
- **DecisionVector:** Fixed 19-signal numerical summary of a visitor's scrubbed question plus fallback metadata, serializable into a compact base64url `vec` token for stateless `/resolve` follow-ups.
- **Hairline divider / Parked steps:** Clean `1px` horizontal borders separating `Step 1` on the active editorial panel from downstream steps in `.directory-list`.
- **Micro-dollar (`micros`):** Integer currency unit equal to one millionth of a US dollar (`$1.00 = 1,000,000` micros), avoiding floating-point drift in spend checks.
- **`noul` question:** Gemini Decisions question type returning a continuous calibrated score on `[0.0, 1.0]`.
- **OutOfScopeResolution:** Deterministic resolution returned when a visitor lives outside Utah and the Idaho birth-record preview, showing honest state coverage plus United States federal guides.
- **PlainDartMatcher (`packages/civicdesk_match`):** Deterministic scorer producing a `DecisionVector` locally at `$0.00` when Gemini is unset, capped, failing closed, or unreachable.
- **Route Card (`routes/*.json`):** Version-controlled JSON document describing one government or court task in verified plain language, complete with official `https://` links, tappable channels, and monitoring assertions.
- **Route Pass:** The ordered card sequence built by `RouteAssembler` (`Step 1` active today; all remaining steps parked quietly below in dependency order).
- **SpendGuard:** Multi-layer budget circuit breaker protecting `$0.25/day`, `$3.00/month` soft fallback, and `$4.00/month` hard stop inside an upstream `$5.00` GCP cap.
- **UiNode AST (`packages/civicdesk_ui`):** Immutable pure-Dart HTML5 node tree rendered by Jaspr at build time and serialized identically by the Cloudflare Worker at runtime.
- **Watch (`tools/watch`):** Weekly GitHub Actions job that SHA-256 hashes official `.gov` sources and runs `gemini-decision-2` assertions only when page or PDF hashes change.
