# Back-office watch and calibration

Government agency links, fees, and court rules go stale silently. CivicDesk uses `gemini-decision-2` in two offline/back-office tools so cards drift only when official sources change.

## 1. Weekly source watch (`tools/watch`)

Runs every Monday via `.github/workflows/watch.yml`:

1. **Fingerprint first (`$0.00`):** Fetches each `source.url` on a route card, collapses whitespace, and computes a SHA-256 digest. If the digest matches `last_checked_sha256`, no Gemini call is made.
2. **Per-card executable assertions:** When content changes (or a court PDF changes), `WatchRunner` sends the official source text (or inline PDF up to 50 MB at `resolution: "medium"`) to `gemini-decision-2` alongside every boolean `assertion` stored on that card (for example, *"Does the Utah Courts page still list a $375 filing fee?"*).
3. **Materiality score (`0..4`):** A `ScoreQuestion` grades whether a page edit is cosmetic (`0..1`) or procedural (`3..4`). Only broken assertions or scores `>= 2.5` raise a review flag for the maintainer.

## 2. Calibration lab (`tools/calibrate`)

Fixed cutoffs (`danger >= 0.20`, `state >= 0.80`, `goal >= 0.60`, `done_court_order in [0.20, 0.70)`) are tested against labeled edge cases (typos, panic/safety phrases, cross-state birth certificates, divorce decrees):

```sh
dart run civicdesk_calibrate:calibrate --cards routes
```

The release gate requires `dangerRecall == 100%` before shipping any routing or model update.
