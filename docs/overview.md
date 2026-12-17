# Product overview

CivicDesk is a calm wayfinding tool for adults navigating name changes, driver licenses, birth certificates, and emergency safety orders in the Mountain West (starting in Utah, with cross-state birth-state routing such as Utah residence plus Idaho birth certificate).

## Design goal: reduce executive-function load

Someone opening CivicDesk may be stressed, dyslexic, using a screen reader, or worried about safety or money. Showing a three-column matrix of agencies, statutory citations, and fees causes visitors to freeze or abandon the task.

CivicDesk breaks the workflow into three deliberate pieces:

1. **One box (`/`):** No state dropdowns, no account login, and no cookies. Type what is happening in plain, messy words.
2. **At most one follow-up tap (`/resolve`):** Only shown when the answer literally changes which building you start at (for example, whether a judge has already signed a name-change order, or which state you live in when omitted).
3. **One step today + parked steps (`/ask` or static card URL):** Shows only Step 1 on top with exact office, fee, typical timeline, what happens after you finish, and relevant fee-waiver or privacy drawers pre-opened when triggered. Remaining steps wait quietly below a perforated seam in dependency order.

## Explicit non-goals

- **No open-ended chat:** Visitors never manage conversation turns or read unverified generative text.
- **No user document uploads:** Visitors never upload court letters, IDs, or PDFs containing personal data.
- **No client-side telemetry:** Zero analytics, zero cookies, zero third-party requests.
- **No legal advice:** Every card shows where to go, what the official office says it requires, and the direct `.gov` link.
