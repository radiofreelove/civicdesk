# Roadmap

| Phase | Deliverable | Gate | Status |
| --- | --- | --- | --- |
| 0. Groundwork | SHA-256 Dart workspace, Editorial design system, UK Home Office linter, Decision 2 client, D1 schema, Worker hardening, 10 seed cards, docs, and wiki | CI green, 69-case offline calibration 100%, Worker runtime tests pass, preview deployed on Cloudflare | Done |
| 1. Utah lab calibration | 15 verified Utah cards and 300 labeled Utah queries (including typos, Spanish, and adversarial steering) | `>= 95%` routing accuracy and `100%` danger recall | Next |
| 2. Utah public launch | Accessibility walkthrough with adult testers, `GEMINI_API_KEY` set on Worker, apex `civicdesk.net` route attached | Zero WCAG failures, zero PII in logs, owner sign-off | Planned |
| 3. Weekly watch & Bill Radar | Automated PR alerts when `.gov` pages, court PDFs, or legislative bills change card claims | Planted change detected in one run | Planned |
| 4. Idaho, Montana, Wyoming, Spanish | Full route-card coverage for neighboring states and verified Spanish cards | Each state passes its own calibration gate | Planned |
| 5. Routine operation | Weekly watch runs and monthly D1 vs. Cloud Billing reconciliation | No verified card older than 90 days without a check | Planned |
