# CivicDesk engineering rules

These rules apply to every human and automated contributor working in this repository.

## 1. Core invariant: Decision 2 picks the page, humans write every word

1. No generative model ever writes text a public visitor reads.
2. At the front door, `gemini-decision-2` evaluates 19 fixed questions over the scrubbed input and returns calibrated probabilities and 0 output tokens.
3. Deterministic Dart code in `civicdesk_decide` turns those probabilities into pre-written route cards approved in `routes/`.
4. Back-office watch jobs verify official `.gov` pages and court PDFs with `gemini-decision-2` and exit with code `1` when a card drifts (automated PR creation is planned in Phase 3).

## 2. Plain language and UK Home Office accessibility rules

Every route card and public UI string follows the UK Home Office Accessibility Posters and plain-language rules enforced by `packages/civicdesk_rules`:

1. Everyday words first. Legalese (`ex parte`, `in forma pauperis`, `affidavit`, `petitioner`, statutory citations) is banned unless placed in double quotes, listed in `allowedOfficialTerms`, and explained in plain English in the same paragraph.
2. No idioms or figures of speech.
3. Short sentences (`<= 24` words per sentence), short paragraphs (`<= 3` sentences), and short lists (`2 to 6` items).
4. Descriptive button and link labels starting with an action verb. Never `Click here` or `Learn more`.
5. No words with 4 or more consecutive uppercase letters unless listed in the explicit acronym allowlist. No italics or underlines in prose.
6. Every card must explain what happens next and how long it usually takes.
7. Any card listing a voice phone number must also provide a non-voice channel (SMS, TTY, webchat, or online form).
8. Core auto night mode (`prefers-color-scheme`) plus zero-JS Day/Auto/Night contrast selection must preserve WCAG 2.2 AA contrast (`>= 4.5:1`) across all surfaces.

## 3. Privacy and security invariants

1. Zero JavaScript on all public pages (`Content-Security-Policy: script-src 'none'`).
2. Zero cookies, zero analytics, zero tracking pixels, zero third-party font or CDN fetches.
3. Visitor questions are scrubbed by `PiiScrubber`, capped at 400 characters, never logged, and never written to D1.
4. D1 (`civicdesk-ledger`) stores only aggregate UTC daily and monthly micro-dollar totals and call counts.
5. No `dart:io` imports inside `packages/civicdesk_ui` or `edge/worker`, and no Firebase, analytics, or crash-reporting packages anywhere in the workspace (`tools/repo_check` enforces this).

## 4. Cost invariants

1. Money is stored and calculated in integer micro-dollars (`1 USD = 1,000,000` micro-dollars), never floating-point dollars.
2. `SpendGuard` pauses front-door AI calls at `$3.00/month` (switching smoothly to `civicdesk_match`) and stops all Gemini calls at `$4.00/month` under the `$5.00` Google project cap.
3. Static assets, `/ask` Worker routing, D1 reads/writes, and GitHub Actions runners stay on `$0.00` tiers with fail-closed limits.

## 5. House style and verification

1. Sentence-case headings, straight quotes (`"` and `'`), no em-dashes, no en-dashes, no emoji, and no directional Unicode symbols in text.
2. Pin every GitHub Action in `.github/workflows/` by full commit SHA (40 or 64 hex chars) with `persist-credentials: false` and explicit `permissions:`.
3. Update `docs/` and `wiki/` in the same change as code, link every doc in `docs/README.md`, and run `dart format`, `dart analyze --fatal-infos`, all `dart test` suites, `check_copy.dart`, and `repo_check.dart` before pushing.
