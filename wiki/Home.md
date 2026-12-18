# CivicDesk Engineering Wiki

CivicDesk is a zero-JavaScript wayfinding tool built on the CivicDesk Editorial System that helps stressed or overwhelmed people turn an everyday description of a legal or government chore into a verified 1 to 3 step Route Pass.

If you are reading this from a skeptical engineering angle (can an AI civic site be safe, cheap, accessible, and not make up legal advice?), this wiki explains the exact mechanisms in code rather than marketing claims.

## Core claims and where to check them

| Claim | Mechanism in code | Deep dive |
| --- | --- | --- |
| The model never writes text seen by visitors | `POST /v1beta/decisions` (`gemini-decision-2`) returns 18 calibrated numbers only; 0 output tokens | [Why zero generative text](Why-zero-generative-text.md) |
| Covered and out-of-scope requests route safely | Deterministic `RouteAssembler` across 10 reviewed JSON Route Cards (`routes/*.json`), with 988 / national safety first and honest out-of-scope pages | [How a question is routed](How-a-question-is-routed.md) |
| Hosting and database stay at `$0.00/month` | Cloudflare Workers Static Assets Free + Workers Free (`ASK_RATE_LIMITER`) + D1 Free + public GitHub Actions | [Zero-dollar stack and spend guard](Zero-dollar-stack-and-spend-guard.md) |
| API costs cannot silently run away | Layered D1 integer micro-dollar guards (`$0.25/day`, `$3/mo`, `$4/mo`), fail-closed D1 reads, and AI Studio `$5` project cap | [Zero-dollar stack and spend guard](Zero-dollar-stack-and-spend-guard.md) |
| Plain language and UK Home Office rules hold in CI | Nine deterministic linter checks in `civicdesk_rules` fail builds on legalese, idioms, or bad CTAs | [Plain language and UK Home Office rules](Plain-language-and-UK-Home-Office-rules.md) |
| Auto night mode works with `script-src 'none'` | CSS `@media (prefers-color-scheme: dark)` + `light-dark()` + quiet footer `:has()` radio controls | [Auto night mode without JavaScript](Auto-night-mode-without-JavaScript.md) |
| Visitor questions are scrubbed and never stored | Zero cookies, zero tracing, `PiiScrubber` before Gemini, transparent `/privacy/` disclosure for Google Paid API logs, zero text in D1 | [Privacy and threat model](Privacy-and-threat-model.md) |

## Repository map

This wiki mirrors `/wiki/*.md` on `main` via [wiki-sync.yml](../.github/workflows/wiki-sync.yml). Every link inside this wiki is checked in CI by `tools/repo_check`.

- Start building or auditing locally: [Verify it yourself](Verify-it-yourself.md)
- Read the terse questions first: [FAQ for skeptics](FAQ-for-skeptics.md)
- Understand SHA-256 Git tooling quirks: [Git SHA-256 notes](Git-SHA-256-notes.md)
- Browse canonical engineering ADRs and specs: [docs index](../docs/README.md)
