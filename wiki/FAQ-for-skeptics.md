# FAQ for Skeptics

Direct answers to the sharpest objections an engineer would ask first.

### Why use Gemini at all if all route cards are static JSON?

Real visitors do not write database keys. A single query like *"I moved from Idaho to Provo after my divorce and feel lost fixing my license and birth certificate"* carries two jurisdictions (`residence_state = UT`, `birth_state = ID`), an already-completed milestone (`done_divorce_decree`), two parallel destinations, and an overwhelm signal.

`gemini-decision-2` scores all 18 dimensions in one `$0.00016` call returning numbers only (`0` output tokens). If the API key is missing, capped, or offline, `PlainDartMatcher` still scores the same 18-signal vector locally using bounded edit distance, at slightly lower tolerance for complex phrasing.

### Why refuse generative text completely? Can prompts not stay grounded?

Prompted JSON or retrieval-augmented chat models can still invent a filing fee, transpose digits on a clerk phone number, or drift into *"you should file this motion"*. Removing the text decoder at the API level guarantees zero unreviewed prose reaches a visitor. Every rendered paragraph is an immutable file in Git checked by `civicdesk_rules` and human review.

### Isn't zero JavaScript (`script-src 'none'`) limiting or performative?

Every interactive requirement on CivicDesk works natively in HTML5 and CSS:

- Night mode: `@media (prefers-color-scheme: dark)` + `:root:has(#theme-day:checked)`
- Persisting manual theme across submissions: radio buttons linked via HTML `form="ask-form"`
- Auto-expanding question box: CSS `field-sizing: content`
- Smooth expandable guidance cards: HTML `<details>` with CSS `details::details-content` transitions
- Multi-step disambiguation: stateless POST `/resolve` with a compact numeric token

Meanwhile, `script-src 'none'` eliminates XSS execution paths, third-party script supply-chain risk, and accidental browser telemetry in one line.

### Why compile Dart to JavaScript for Cloudflare Workers instead of using TypeScript?

Because writing `RouteAssembler`, `SpendGuard`, `DecisionVector`, and `CivicPages` once in Dart eliminates drift between static site generation (`site/`), edge dynamic routing (`edge/worker`), and CI verification tools (`tools/calibrate`, `tools/watch`). `tools/repo_check` enforces zero `dart:io` imports in shared UI and edge packages, and `worker_runtime_test.mjs` exercises the compiled `worker.mjs` directly under Node.js.

### Could Cloudflare or Google Cloud still send a surprise bill?

Here is the failure mode under a traffic flood:

- Static pages on Cloudflare Workers Static Assets Free do not count against Worker request limits.
- Dynamic `/ask` and `/resolve` hits above 100,000/day return a Workers Free quota error rather than billing overage.
- Even inside the 100k/day window, D1 `SpendGuard` pauses Gemini calls at `$0.25/day` and `$3.00/month`, falling back silently to `$0.00` local matching in `PlainDartMatcher`.
- The dedicated Google AI Studio GCP project enforces a `$5.00/month` ceiling upstream.

Cloudflare R2 is intentionally left unused because provisioning R2 requires enabling a billing subscription.

### Wait: does sending a scrubbed question to Gemini still count as "sending data to Google"?

Yes, and CivicDesk says so explicitly in [Privacy and threat model](Privacy-and-threat-model.md). `PiiScrubber` strips emails, phone numbers, SSNs, addresses, dates, and 5+ digit numbers at the Cloudflare edge before calling Gemini on the Paid API tier. Visitors who want zero external classification can also browse [the static card directory](Architecture-at-a-glance.md) directly, or fork and deploy with `GEMINI_API_KEY` unset so only `PlainDartMatcher` runs.

See also [FAQ in docs](../docs/faq.md).
