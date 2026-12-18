# Plain Language and UK Home Office Rules

Stressed people dealing with courts, vital records, crisis support, or safety orders cannot parse bureaucratic prose. Instead of asking writers or an LLM to "try to keep copy friendly," CivicDesk bakes plain-language and accessibility rules into a deterministic Dart package (`packages/civicdesk_rules`) that breaks CI if violated.

## Rules implemented in code

All nine checks live in [rules.dart](../packages/civicdesk_rules/lib/src/rules.dart) and trace directly to the UK Home Office Designing for Accessibility poster series (`Autistic spectrum`, `Screen readers`, `Low vision`, `Dyslexia`, `Physical or motor`, `Deaf or hard of hearing`, `Anxiety`).

| Rule ID | UK Home Office principle | Automated assertion |
| --- | --- | --- |
| `house_style` | Clean readable punctuation | Rejects curly quotes, em/en dashes, exclamation marks, emoji, directional arrows in body prose |
| `plain_language` | Write in plain language (Autistic spectrum / Deaf) | Rejects ~45 legal terms (`affidavit`, `ex parte`, `in forma pauperis`, `petitioner`, `pursuant to`, raw code sections) unless inside `"double quotes"`, listed in `allowed_official_terms`, and explained in plain words in that same text field |
| `no_idioms` | Do not use figures of speech or idioms (Autistic spectrum / Deaf) | Rejects phrases like `red tape`, `jump through hoops`, `catch-22`, `in limbo`, `ballpark`, `silver bullet` |
| `sentence_and_density` | Simple sentences, bullets, no walls of text (Autistic spectrum / Dyslexia) | Max 24 words per sentence, max 3 sentences per paragraph, 2 to 6 checklist items per list |
| `descriptive_actions` | Make buttons and links descriptive (Screen readers / Autistic spectrum) | Bans `Click here`, `Learn more`, `Submit`, `Continue`; requires CTA text of 3 to 9 words starting with an action verb (`Open`, `Start`, `Read`, `Download`, `Check`, `Call`) |
| `dyslexia_formatting` | Avoid underlines, italics, ALL CAPS, centered/justified prose (Dyslexia) | Bans 4+ letter all-caps words outside a strict agency/accessibility acronym allowlist (`DMV`, `DLD`, `BCI`, `PDF`, `TTY`, `SMS`, `SSN`); bans `<em>`, `<i>`, `<u>`, and centered/justified body styles in rendered HTML |
| `anxiety_expectations` | Explain clearly what will happen next (Anxiety) | Requires a non-empty `what_happens_next` timeframe, clear `fee_summary`, `YYYY-MM-DD` `last_checked`, and an `https://` official link matching `official_domain` |
| `deaf_non_phone_channel` | Never make telephone the only contact option (Deaf or hard of hearing) | If a route card includes any `voice` contact channel, at least one `sms`, `tty`, `webchat`, `web`, `email`, or `online_filing` channel must sit alongside it |
| `no_legal_advice` | Clear informational boundary | Rejects outcome promises or legal directives (`we advise`, `you should`, `guaranteed`, `the judge will approve`) |

## When legalese cannot be avoided

Official government forms do not rename themselves. A clerk at the counter may literally ask for `"In Forma Pauperis"` or `"Affidavit"`.

To stay honest without making visitors guess, `plain_language` permits an official term **only when all three conditions hold**:

1. The exact term appears in double quotes (example: `"Waiver of Court Fees"` or `"Ex Parte"`).
2. The term is explicitly registered in that card's `allowed_official_terms` list.
3. A plain-English explanation appears in the very same paragraph (`...often called "Ex Parte" on the form, which means...`).

## Inspecting or running the linter yourself

Run worked good-vs-bad examples or check every JSON card in `routes/`:

```sh
dart run packages/civicdesk_rules/bin/check_copy.dart --example
dart run packages/civicdesk_rules/bin/check_copy.dart --cards routes
```

You can also lint arbitrary prose from the command line:

```sh
dart run packages/civicdesk_rules/bin/check_copy.dart --text "You should jump through hoops pursuant to statute."
```

See [Plain language and UK Home Office rules](../docs/plain-language-and-rules.md), [Accessibility](../docs/accessibility.md), and [ADR-0006](../docs/decisions/0006-uk-home-office-plain-language-rules.md).
