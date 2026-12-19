# Back-office watch and calibration

Government agency links, fees, and court rules go stale silently. CivicDesk uses HTTP link checks and `gemini-decision-2` in offline and scheduled tools so cards drift only when official sources change.

## 1. Weekly source watch and link checks (`tools/watch`)

Runs every Monday via `.github/workflows/watch.yml` (and on PRs/weekly via `.github/workflows/link-check.yml`):

1. **Full-card HTTPS link check (`$0.00`):** Sends `CivicDeskWatch/1.0 (+https://civicdesk.net/how-it-works/)` as the `User-Agent` to `official_url`, every HTTP(S) entry in `contact_channels`, and every `sources[].url` (plus `https://` links extracted from `packages/civicdesk_ui/lib/src/pages.dart` when `--ui-file` is passed). HTTP `404`, `410`, other `>= 400` statuses, and network errors raise hard failure flags; HTTP `403` WAF blocks log manual-verification warnings without masking genuine 404s.
2. **Fingerprint first (`$0.00`):** Normalizes whitespace on each fetched `source.url` response body and computes a SHA-256 digest. If every source matches its `last_checked_sha256`, no Gemini call is made.
3. **One combined Decision 2 check per changed card:** When any source digest differs (or has no baseline SHA-256), `WatchRunner` concatenates all fetched `card.sources` plain texts labelled with `[SOURCE: <url>]` into one `gemini-decision-2` request alongside every boolean `assertion` stored on that card, checking `SpendGuard` before the call and accumulating actual monthly micro-dollar usage across cards.
4. **Materiality score (`0..4`) and exit code:** A `ScoreQuestion` grades whether changes are cosmetic (`0..1`) or procedural (`3..4`). Any broken assertion, materiality score `>= 2.5`, or hard HTTP link failure exits with code `1`. `--links-only` runs HTTP status checks without calling Decision 2 (used in `link-check.yml` and keyless `watch.yml` runs).

## 2. Calibration lab (`tools/calibrate`)

Fixed cutoffs (`danger >= 0.20`, `state >= 0.80`, `goal >= 0.60`, `done_court_order in [0.20, 0.70)`, `done_marriage_cert >= 0.70`) are tested against 69 labeled edge cases (typos, apostrophe variants, Spanish crisis phrases, false-alarm idioms, fuzzy-collision words, cross-state birth certificates, marriage certificates, and divorce decrees):

```sh
dart run civicdesk_calibrate:calibrate --cards routes
# Optional manual live check (costs ~$0.011 at ~1,580 tokens x 69 cases):
GEMINI_API_KEY=... dart run civicdesk_calibrate:calibrate --cards routes --live
```

CI runs the offline suite against `PlainDartMatcher` and `RouteAssembler`, requiring `dangerRecall == 100%`, `dangerFalseAlarms == 0`, and `primaryAccuracy == 100%`. Passing `--live` runs the same 69 cases against `gemini-decision-2` paired with the deterministic `PlainDartMatcher` safety backstop and reports total input tokens and integer micro-dollar cost.
