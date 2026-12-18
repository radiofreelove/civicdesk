# Product overview

CivicDesk is a calm wayfinding tool for adults navigating name changes, driver licenses, birth certificates, crisis lines, and protective orders in Utah (plus Idaho birth certificate preview and United States federal guides).

## Design goal: reduce executive-function load

Someone opening CivicDesk may be stressed, dyslexic, using a screen reader, or worried about safety or money. Showing a three-column matrix of agencies, statutory citations, and fees causes visitors to freeze or abandon the task.

CivicDesk breaks the workflow into three deliberate pieces:

1. **One box (`/`):** No state dropdowns, no account login, and no cookies. Type what is happening in plain, messy words, with an explicit reminder not to share names, birth dates, or street addresses.
2. **At most one follow-up tap (`/resolve`):** Only shown when the answer changes which office you start at (for example, whether a judge has already signed a name-change order, or which state applies, including `"My state is not listed"`, with zero pre-checked options).
3. **One step today + parked steps (`/ask` or static card URL):** Shows only Step 1 on top with exact office, cost, typical timeline, tappable contact links, and relevant fee-waiver or privacy drawers pre-opened when triggered. Remaining steps wait quietly below a hairline divider in dependency order. Requests outside covered states explain coverage honestly and link to federal Social Security and passport guides instead of defaulting to Utah.

## Explicit non-goals

- **No open-ended chat:** Visitors never manage conversation turns or read unverified generative text.
- **No user document uploads:** Visitors never upload court letters, IDs, or PDFs containing personal data.
- **No client-side telemetry:** Zero analytics, zero cookies, zero client JavaScript, zero third-party font fetches.
- **No legal advice:** Every card shows where to go, what the official office says it requires, and the direct `.gov` link.
