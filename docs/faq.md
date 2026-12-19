# FAQ for skeptics

### Why use an AI model at all instead of keyword search?

Keyword search fails on real human phrasing. Someone typing *"I live in Provo, my ex checks the paper, already got my divorce paper with my old name"* needs us to distinguish `residence_state = utah`, `done_divorce_decree = 0.95` (skipping a new court petition), and `privacy_pub_fear = 0.95` (opening privacy help). A 19-question `gemini-decision-2` call understands all 19 dimensions at once for `$0.00016` and returns calibrated numbers only (including `done_marriage_cert` so recently married visitors skip petitioning a court). Meanwhile, a zero-AI `PlainDartMatcher` still sits behind it so the site never breaks if AI is paused.

### Why zero JavaScript (`script-src 'none'`)?

Because a single security header (`script-src 'none'`) makes entire classes of XSS, supply-chain script injection, and accidental analytics leaks impossible for visitors to run. Auto night mode, Day/Auto/Night radio overrides, hairline layouts, and expandable `<details>` disclosures all work natively in CSS and HTML5.

### Does the Day / Auto / Night toggle track visitors with cookies or localStorage?

No. Default night mode uses `@media (prefers-color-scheme: dark)` and `light-dark()`. Clicking `Day` or `Night` in the footer toggles a pure HTML radio input styled with `:root:has(#theme-day:checked)` and `:root:has(#theme-night:checked)`. Submitting `/ask` or `/resolve` passes that `theme` radio field along with the form POST via `form="ask-form"` / `form="resolve-form"` so the choice stays active on the result page without storing anything in cookies, localStorage, or D1.

### Why Cloudflare Workers + D1 instead of Firebase Hosting + Cloud Run?

Firebase Blaze and Cloud Run expose uncapped egress, build, and Artifact Registry storage billing alongside the owner's Google Cloud account. Putting CivicDesk's web tier on Cloudflare Workers Static Assets (`$0.00` unlimited static requests) and D1 Free (fail-closed at daily row limits and fail-closed on read errors) isolates the dedicated GCP project strictly to `generativelanguage.googleapis.com` under a `$5.00` AI Studio spend cap.

### How do I know `PiiScrubber` really runs before Gemini sees anything?

Read [packages/civicdesk_decide/lib/src/pii_scrubber.dart](../packages/civicdesk_decide/lib/src/pii_scrubber.dart) and [edge/worker/bin/worker.dart](../edge/worker/bin/worker.dart). `PiiScrubber.scrub(rawQuestion)` executes before `SpendGuard` and before `Decision2Client.evaluateFrontDoor(scrubbed)`. `edge/test/worker_runtime_test.mjs` proves that an email in the POST body is replaced with `[email removed]` before `fetch()` is called. See also `/privacy/` on the live site for what CivicDesk keeps, what is scrubbed, and Google's 55-day abuse-monitoring retention policy.

### Why compile Dart to JavaScript for the Worker instead of writing TypeScript?

Using `dart compile js -O2` lets `civicdesk_model`, `civicdesk_decide`, `civicdesk_match`, and `civicdesk_ui` run identically in native CLI tests, the Jaspr static build, and the Cloudflare Worker. There is no second language re-implementation of `RouteAssembler` or `SpendGuard` to drift out of sync.

### How do `civicdesk.net` and `preview.civicdesk.net` differ?

`civicdesk.net` is the public production domain. `preview.civicdesk.net` points to the staging hostname on the same zone and serves `X-Robots-Tag: noindex, nofollow` so staging checks stay out of search engines.
