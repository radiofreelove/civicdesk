# Plain language and UK Home Office rules

Every route card under `routes/` and every public HTML page built by `site/` is checked automatically by `packages/civicdesk_rules` against nine deterministic rules derived from the UK Home Office Digital Accessibility Posters and plain-language standards.

## Mapping rules to UK Home Office guidance

| Rule ID | Poster source | What the code enforces |
| --- | --- | --- |
| `house_style` | Readability and hygiene | Straight ASCII quotes, zero em/en dashes, zero exclamation marks, zero emoji, zero directional Unicode glyphs in text |
| `plain_language` | Autistic spectrum / Deaf ("write in plain language") | Rejects ~45 legalese terms (`ex parte`, `in forma pauperis`, `affidavit`, `petitioner`, `pursuant to`, raw statutory citations) unless an official form term is in double quotes, listed in `allowed_official_terms`, and explained plainly in the same field |
| `no_idioms` | Autistic spectrum / Deaf ("don't use figures of speech and idioms") | Rejects idioms like `red tape`, `jump through hoops`, `catch-22`, `in limbo`, `ballpark`, `silver bullet` |
| `sentence_and_density` | Autistic spectrum / Dyslexia ("simple sentences and bullets", "don't create a wall of text") | Maximum 24 words per sentence, maximum 3 sentences per paragraph, 2 to 6 items per checklist |
| `descriptive_actions` | Autistic spectrum / Screen readers ("make buttons descriptive", "write descriptive links") | Rejects `Click here`, `Learn more`, `Submit`, `Continue`; requires CTA labels of 3 to 9 words starting with an action verb (`Open`, `Start`, `Read`, `Download`, `Call`) |
| `dyslexia_formatting` | Dyslexia ("don't underline, use italics, or write in capitals", "align text to the left") | Rejects 4+ uppercase words outside a strict acronym allowlist (`DMV`, `DLD`, `BCI`, `PDF`, `TTY`, `SMS`, `SSN`); bans `<em>`, `<i>`, `<u>`, centered prose, and justified prose in generated HTML |
| `anxiety_expectations` | Anxiety ("explain what will happen after", "make important information clear") | Requires concrete next-step timing in `what_happens_next`, explicit fee summary, `YYYY-MM-DD` `last_checked`, and `https` URL matching `official_domain` |
| `deaf_non_phone_channel` | Deaf or hard of hearing ("don't make telephone the only means of contact") | If any `voice` channel is listed on a card, at least one `sms`, `tty`, `webchat`, `web`, `email`, or `online_filing` channel must sit alongside it |
| `no_legal_advice` | CivicDesk scope boundary | Rejects directive or outcome-predicting phrases (`you should`, `we advise`, `guaranteed`, `the judge will approve`) |

## Running the linter locally

Run the built-in worked examples or validate all JSON cards with zero network calls:

```sh
dart run packages/civicdesk_rules/bin/check_copy.dart --example
dart run packages/civicdesk_rules/bin/check_copy.dart --cards routes
dart run packages/civicdesk_rules/bin/check_copy.dart --text "File a petition pursuant to U.C.A. 78B-1-101."
```
