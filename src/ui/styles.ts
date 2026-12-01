export const STYLESHEET = `/* CivicDesk Clean-Slate Design System — Civic Paper & Slate
 * Zero legacy assets. WCAG 2.2 AA + AAA (>=7:1 text, >=4.5:1 non-text, >=44px targets, 320px reflow).
 */
@font-face {
  font-family: "Atkinson Hyperlegible Next";
  font-style: normal;
  font-weight: 400;
  font-display: swap;
  src: url("/assets/fonts/atkinson-hyperlegible-next-latin-400-normal.woff2") format("woff2");
}

@font-face {
  font-family: "Atkinson Hyperlegible Next";
  font-style: normal;
  font-weight: 700;
  font-display: swap;
  src: url("/assets/fonts/atkinson-hyperlegible-next-latin-700-normal.woff2") format("woff2");
}

:root {
  --bg-page: #FAF9F6;
  --bg-surface: #FFFFFF;
  --bg-subtle: #F0EFEA;
  --ink-primary: #141B24;
  --ink-secondary: #374151;
  --accent-primary: #1B4D3E;
  --accent-hover: #13382D;
  --accent-soft: #E8F2EE;
  --border-subtle: #D8D5CE;
  --border-default: #6B7280;
  --border-strong: #141B24;
  --focus-ring: #0F4C81;

  --radius-sm: 0.375rem;
  --radius-md: 0.625rem;
  --radius-lg: 0.875rem;
  --shadow-card: 0 1px 3px rgba(20, 27, 36, 0.04), 0 1px 2px rgba(20, 27, 36, 0.03);
  --shadow-hover: 0 4px 12px rgba(27, 77, 62, 0.08);

  --rule-bg: #E8F2EE;
  --rule-ink: #10372B;
  --rule-border: #1B4D3E;

  --judge-bg: #FDF4E3;
  --judge-ink: #5C3400;
  --judge-border: #7C4A03;

  --court-bg: #FCECEC;
  --court-ink: #631414;
  --court-border: #7A1C1C;

  --local-bg: #EDF1FA;
  --local-ink: #1D2C52;
  --local-border: #2B3F70;
}

*,
*::before,
*::after {
  box-sizing: border-box;
}

html {
  font-size: 100%;
  scroll-padding-top: 1.5rem;
}

html:has(.cd-exit-bar) {
  scroll-padding-top: 6.5rem;
}

body {
  margin: 0;
  background-color: var(--bg-page);
  color: var(--ink-primary);
  font-family: "Atkinson Hyperlegible Next", "Atkinson Hyperlegible", -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, "Helvetica Neue", Arial, sans-serif;
  font-size: 1.125rem;
  line-height: 1.55;
  text-align: start;
}

a {
  color: var(--accent-primary);
  text-decoration-thickness: 2px;
  text-underline-offset: 0.18em;
}

a:hover {
  color: var(--accent-hover);
}

:focus-visible {
  outline: 3px solid var(--focus-ring);
  outline-offset: 2px;
}

.cd-skip-links {
  position: relative;
}

.cd-skip {
  position: absolute;
  inset-block-start: 0.5rem;
  inset-inline-start: 0.5rem;
  z-index: 120;
  width: 1px;
  height: 1px;
  margin: 0;
  padding: 0;
  overflow: hidden;
  clip-path: inset(50%);
  white-space: nowrap;
  background: var(--ink-primary);
  color: var(--bg-surface);
  border: 2px solid var(--bg-surface);
  border-radius: var(--radius-sm);
  font-weight: 700;
  text-decoration: none;
}

.cd-skip:focus {
  width: auto;
  height: auto;
  min-height: 44px;
  padding: 0.5rem 1rem;
  overflow: visible;
  clip-path: none;
  display: inline-flex;
  align-items: center;
  inset-inline-start: 0.75rem;
}

.cd-shell {
  max-width: 46rem;
  margin-inline: auto;
  padding-inline: clamp(0.65rem, 3.5vw, 1rem);
  padding-block: 0.5rem 2.5rem;
}

.cd-header {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  justify-content: space-between;
  gap: 0.75rem;
  padding-block: 0.875rem 1rem;
  margin-block-end: 1.25rem;
  border-block-end: 1px solid var(--border-subtle);
}

.cd-brand {
  display: inline-flex;
  align-items: center;
  gap: 0.55rem;
  min-height: 44px;
  color: var(--ink-primary);
  font-size: 1.25rem;
  font-weight: 700;
  text-decoration: none;
}

.cd-brand-mark {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  width: 2rem;
  height: 2rem;
  border-radius: var(--radius-sm);
  background: var(--accent-primary);
  color: var(--bg-surface);
}

.cd-nav {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 0.35rem;
}

.cd-nav a {
  display: inline-flex;
  align-items: center;
  min-height: 44px;
  padding: 0.35rem 0.75rem;
  border: 1.5px solid transparent;
  border-radius: 999px;
  color: var(--ink-primary);
  font-size: 0.96rem;
  font-weight: 700;
  text-decoration: none;
  transition: background-color 140ms ease, border-color 140ms ease, color 140ms ease;
}

.cd-nav a:hover {
  background: var(--bg-subtle);
  text-decoration: underline;
}

.cd-nav a[aria-current="page"] {
  background: var(--accent-soft);
  color: var(--rule-ink);
  border-color: var(--accent-primary);
}

/* Strictly scoped sticky Quick Exit (safety_sensitive: true routes only) */
.cd-exit-bar {
  position: sticky;
  top: 0.35rem;
  z-index: 50;
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  justify-content: space-between;
  gap: 0.75rem;
  padding: 0.65rem 0.95rem;
  margin-block-end: 1.1rem;
  background: var(--bg-surface);
  border: 2px solid var(--border-strong);
  border-radius: var(--radius-md);
  box-shadow: var(--shadow-card);
}

.cd-exit-hint {
  margin: 0;
  font-size: 0.94rem;
  color: var(--ink-secondary);
}

.cd-exit-btn {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  gap: 0.45rem;
  min-height: 44px;
  padding: 0.5rem 0.95rem;
  background: var(--ink-primary);
  color: var(--bg-surface);
  border: 2px solid var(--ink-primary);
  border-radius: var(--radius-md);
  font-size: 0.98rem;
  font-weight: 700;
  text-decoration: none;
}

.cd-exit-btn:hover {
  background: var(--accent-hover);
  border-color: var(--accent-hover);
  color: var(--bg-surface);
}

@media (max-width: 30rem) {
  .cd-exit-btn {
    width: 100%;
  }
}

.cd-support-bar {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 0.5rem;
  padding: 0.65rem 0.85rem;
  margin-block-end: 1.1rem;
  background: var(--bg-surface);
  border: 1.5px solid var(--border-default);
  border-radius: var(--radius-md);
  font-size: 0.95rem;
  overflow-wrap: anywhere;
}

.cd-support-link {
  display: inline-flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 0.35rem;
  min-height: 44px;
  max-width: 100%;
  padding: 0.3rem 0.6rem;
  border: 1.5px solid var(--accent-primary);
  border-radius: var(--radius-sm);
  font-weight: 700;
  text-decoration: none;
  overflow-wrap: anywhere;
}

.cd-context-pill {
  display: inline-flex;
  align-items: center;
  gap: 0.4rem;
  margin: 0 0 0.75rem 0;
  padding: 0.3rem 0.75rem;
  background: var(--accent-soft);
  color: var(--rule-ink);
  border: 1px solid var(--border-subtle);
  border-radius: 999px;
  font-size: 0.9rem;
  font-weight: 700;
  font-variant-numeric: tabular-nums;
}

.cd-step-meta {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  justify-content: space-between;
  gap: 0.5rem;
  margin-block-end: 0.9rem;
}

.cd-step-actions {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 0.5rem;
}

.cd-step-badge {
  display: inline-flex;
  align-items: center;
  gap: 0.45rem;
  padding: 0.28rem 0.72rem;
  background: var(--accent-soft);
  border: 1px solid var(--accent-primary);
  border-radius: 999px;
  font-size: 0.92rem;
  font-weight: 700;
  color: var(--rule-ink);
  font-variant-numeric: tabular-nums;
}

.cd-step-dots {
  display: inline-flex;
  align-items: center;
  gap: 0.24rem;
}

.cd-step-dot {
  width: 0.48rem;
  height: 0.48rem;
  border-radius: 999px;
  border: 1.5px solid var(--accent-primary);
  background: var(--bg-surface);
}

.cd-step-dot.is-active {
  background: var(--accent-primary);
}

.cd-back-link {
  display: inline-flex;
  align-items: center;
  gap: 0.4rem;
  min-height: 44px;
  padding: 0.35rem 0.8rem;
  border: 1.5px solid var(--border-default);
  border-radius: var(--radius-md);
  background: var(--bg-surface);
  color: var(--ink-primary);
  font-size: 0.95rem;
  font-weight: 700;
  text-decoration: none;
  transition: background-color 140ms ease, border-color 140ms ease;
}

.cd-back-link:hover {
  border-color: var(--accent-primary);
  background: var(--bg-subtle);
}

h1 {
  margin: 0 0 0.5rem 0;
  font-size: clamp(1.5rem, 4vw, 2rem);
  line-height: 1.2;
  color: var(--ink-primary);
}

h2 {
  margin: 0 0 0.5rem 0;
  font-size: 1.25rem;
  line-height: 1.3;
  color: var(--ink-primary);
}

h3 {
  margin: 0 0 0.35rem 0;
  font-size: 1.08rem;
  line-height: 1.35;
}

.cd-lead {
  margin: 0 0 1.25rem 0;
  color: var(--ink-secondary);
  font-size: 1.05rem;
}

/* Visual choice & domain grids */
.cd-tile-grid {
  display: grid;
  grid-template-columns: minmax(0, 1fr);
  gap: 0.85rem;
  margin-block-end: 1.35rem;
}

@media (min-width: 34rem) {
  .cd-tile-grid {
    grid-template-columns: repeat(2, minmax(0, 1fr));
  }
  .cd-tile-grid > .cd-tile:last-child:nth-child(odd) {
    grid-column: 1 / -1;
    background: var(--accent-soft);
    border-color: var(--accent-primary);
  }
  .cd-tile-grid > .cd-tile:last-child:nth-child(odd) .cd-tile-icon {
    background: var(--bg-surface);
  }
  .cd-tile-grid > .cd-tile:last-child:nth-child(odd) .cd-tile-cue {
    color: var(--rule-ink);
  }
  .cd-tile-grid > .cd-tile:last-child:nth-child(odd):hover {
    background-color: #DCECE6;
    border-color: var(--accent-hover);
  }
}

.cd-tile {
  display: flex;
  align-items: center;
  gap: 0.75rem;
  min-height: 68px;
  min-width: 0;
  max-width: 100%;
  padding: 0.85rem 0.9rem;
  background: var(--bg-surface);
  border: 1.5px solid var(--border-default);
  border-radius: var(--radius-lg);
  box-shadow: var(--shadow-card);
  color: var(--ink-primary);
  text-decoration: none;
  overflow-wrap: anywhere;
  transition: border-color 140ms ease, box-shadow 140ms ease, background-color 140ms ease;
}

.cd-tile:hover {
  border-color: var(--accent-primary);
  background-color: #FCFDFC;
  box-shadow: var(--shadow-hover);
}

.cd-tile-icon {
  flex: 0 0 auto;
  display: inline-flex;
  align-items: center;
  justify-content: center;
  width: 2.25rem;
  height: 2.25rem;
  border-radius: 0.5rem;
  background: var(--accent-soft);
  color: var(--accent-primary);
}

.cd-tile-body {
  flex: 1 1 auto;
  display: flex;
  flex-direction: column;
  gap: 0.15rem;
  min-width: 0;
}

.cd-tile-title {
  font-size: 1.06rem;
  font-weight: 700;
  color: var(--ink-primary);
}

.cd-tile-cue {
  font-size: 0.93rem;
  color: var(--ink-secondary);
}

.cd-tile-arrow {
  flex: 0 0 auto;
  display: inline-flex;
  align-items: center;
  color: var(--ink-secondary);
  transition: transform 140ms ease, color 140ms ease;
}

.cd-tile:hover .cd-tile-arrow {
  transform: translateX(2px);
  color: var(--accent-primary);
}

.cd-tile-wide {
  grid-column: 1 / -1;
  background: var(--accent-soft);
  border-color: var(--accent-primary);
}

.cd-tile-wide .cd-tile-icon {
  background: var(--bg-surface);
}

.cd-tile-wide .cd-tile-cue {
  color: var(--rule-ink);
}

.cd-tile-wide:hover {
  background-color: #DCECE6;
  border-color: var(--accent-hover);
}

.cd-helper-callout {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  justify-content: space-between;
  gap: 0.65rem;
  padding: 0.7rem 1rem;
  background: var(--bg-surface);
  border: 1px solid var(--border-subtle);
  border-radius: var(--radius-md);
  font-size: 0.96rem;
}

.cd-helper-callout a {
  display: inline-flex;
  align-items: center;
  gap: 0.4rem;
  min-height: 44px;
  font-weight: 700;
  color: var(--accent-primary);
}

.cd-icon,
.cd-icon-sm {
  flex: 0 0 auto;
  fill: none;
  stroke: currentColor;
  stroke-width: 2;
  stroke-linecap: round;
  stroke-linejoin: round;
}

.cd-icon {
  width: 1.25rem;
  height: 1.25rem;
}

.cd-icon-sm {
  width: 1.05rem;
  height: 1.05rem;
}

/* Layer 1: 1-Card Action Pass */
.cd-pass {
  background: var(--bg-surface);
  border: 1px solid var(--border-subtle);
  border-radius: var(--radius-lg);
  box-shadow: var(--shadow-card);
  padding: 1.2rem 1.25rem;
  display: flex;
  flex-direction: column;
  gap: 1.05rem;
}

.cd-pass-head {
  display: flex;
  flex-wrap: wrap;
  align-items: flex-start;
  justify-content: space-between;
  gap: 0.75rem;
  padding-block-end: 0.8rem;
  border-block-end: 1px solid var(--border-subtle);
}

.cd-pass-section {
  padding-block-start: 0.95rem;
  border-block-start: 1px solid var(--border-subtle);
}

.cd-pass-head + .cd-pass-section {
  padding-block-start: 0;
  border-block-start: 0;
}

/* Editable Answer-Chip Strip (WCAG 3.3.7) */
.cd-chip-row {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 0.5rem;
  margin-block-end: 0.95rem;
}

.cd-answer-chip {
  display: inline-flex;
  align-items: center;
  gap: 0.35rem;
  min-height: 44px;
  padding: 0.4rem 0.8rem;
  background: var(--bg-surface);
  border: 1.5px solid var(--border-default);
  border-radius: 999px;
  color: var(--ink-primary);
  font-size: 0.95rem;
  font-weight: 700;
  text-decoration: none;
  transition: background-color 140ms ease, border-color 140ms ease;
}

.cd-answer-chip:hover {
  background: var(--bg-subtle);
  border-color: var(--accent-primary);
}

/* Triple-Encoded Authority Pills (WCAG 1.4.1 + forced-colors + monochrome print) */
.cd-auth-pill {
  display: inline-flex;
  align-items: center;
  gap: 0.38rem;
  padding: 0.32rem 0.7rem;
  border-radius: var(--radius-sm);
  font-size: 0.9rem;
  font-weight: 700;
}

.cd-auth-pill-sm {
  padding: 0.22rem 0.55rem;
  font-size: 0.86rem;
}

.cd-auth-rule_bound {
  background: var(--rule-bg);
  color: var(--rule-ink);
  border: 2px solid var(--rule-border);
}

.cd-auth-judgment_bound {
  background: var(--judge-bg);
  color: var(--judge-ink);
  border: 2px dashed var(--judge-border);
}

.cd-auth-in_court {
  background: var(--court-bg);
  color: var(--court-ink);
  border: 4px double var(--court-border);
}

.cd-auth-local_varies {
  background: var(--local-bg);
  color: var(--local-ink);
  border: 2px dotted var(--local-border);
}

.cd-auth-mixed {
  background: var(--bg-subtle);
  color: var(--ink-primary);
  border: 2px solid var(--border-default);
}

/* Visual Deadline / Clock Strip (COGA 4.4.13 — no ticking timers) */
.cd-clock-stack {
  display: flex;
  flex-direction: column;
  gap: 0.75rem;
}

.cd-clock-box {
  background: var(--bg-subtle);
  border: 1px solid var(--border-subtle);
  border-radius: var(--radius-md);
  padding: 0.9rem;
  display: flex;
  flex-direction: column;
  gap: 0.65rem;
}

.cd-clock-track {
  display: grid;
  grid-template-columns: 1fr;
  gap: 0.5rem;
  list-style: none;
  margin: 0;
  padding: 0;
}

@media (max-width: 33.99rem) {
  .cd-clock-track {
    border-inline-start: 3px solid var(--accent-primary);
    padding-inline-start: 0.75rem;
  }
}

@media (min-width: 34rem) {
  .cd-clock-track {
    grid-template-columns: repeat(3, minmax(0, 1fr));
  }
}

.cd-clock-node {
  background: var(--bg-surface);
  border: 1px solid var(--border-subtle);
  border-radius: var(--radius-sm);
  padding: 0.55rem 0.7rem;
  font-size: 0.94rem;
  font-variant-numeric: tabular-nums;
}

.cd-clock-node strong {
  display: block;
  color: var(--ink-primary);
}

.cd-clock-note {
  margin: 0;
  font-size: 0.96rem;
  color: var(--ink-primary);
}

.cd-date-label {
  font-size: 0.94rem;
  font-weight: 700;
  color: var(--ink-primary);
}

.cd-deadline-preview {
  margin: 0;
  padding: 0.5rem 0.75rem;
  border-radius: var(--radius-sm);
  background: var(--bg-surface);
  border: 1px solid var(--border-subtle);
  color: var(--ink-primary);
  font-size: 0.94rem;
  font-variant-numeric: tabular-nums;
}

.cd-deadline-preview:empty {
  display: none;
}

.cd-deadline-preview.is-warning {
  background: var(--judge-bg);
  color: var(--judge-ink);
  border: 1.5px solid var(--judge-border);
  font-weight: 700;
}

.cd-deadline-preview.is-saved {
  background: var(--rule-bg);
  color: var(--rule-ink);
  border: 1.5px solid var(--rule-border);
  font-weight: 700;
}

/* Document / Proof Chips with grouped OR choices */
.cd-section-label {
  font-size: 0.94rem;
  font-weight: 700;
  color: var(--ink-secondary);
  margin: 0 0 0.45rem 0;
}

.cd-proof-row {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 0.5rem;
}

.cd-proof-chip {
  display: inline-flex;
  align-items: center;
  gap: 0.38rem;
  padding: 0.4rem 0.72rem;
  background: var(--bg-subtle);
  border: 1px solid var(--border-subtle);
  border-radius: var(--radius-sm);
  font-size: 0.94rem;
  font-weight: 700;
  color: var(--ink-primary);
}

.cd-proof-choice-group {
  display: inline-flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 0.38rem;
  background: var(--bg-subtle);
  border: 1px solid var(--border-subtle);
  border-radius: var(--radius-md);
  padding: 0.35rem 0.55rem;
}

.cd-proof-choice-group .cd-proof-chip {
  background: var(--bg-surface);
}

.cd-or-pill {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  padding-inline: 0.2rem;
  color: var(--ink-secondary);
  font-size: 0.875rem;
  font-weight: 700;
}

.cd-shield-box {
  background: var(--judge-bg);
  border: 1.5px solid var(--judge-border);
  border-radius: var(--radius-md);
  padding: 0.75rem 0.95rem;
  color: var(--judge-ink);
  font-size: 0.96rem;
}

/* Visual Notice Matcher */
.cd-notice-box {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 0.85rem;
  padding: 0.85rem 0.95rem;
  background: var(--bg-subtle);
  border: 1px solid var(--border-subtle);
  border-radius: var(--radius-md);
}

.cd-notice-svg {
  max-width: 100%;
  height: auto;
  color: var(--ink-primary);
}

.cd-notice-text {
  flex: 1 1 13rem;
  margin: 0;
  font-size: 0.96rem;
}

/* Action Step List */
.cd-steps {
  list-style: none;
  margin: 0;
  padding: 0;
  display: flex;
  flex-direction: column;
  gap: 0.8rem;
}

.cd-step-item {
  display: flex;
  align-items: flex-start;
  gap: 0.8rem;
  padding: 0.8rem 0.9rem;
  background: var(--bg-page);
  border: 1px solid var(--border-subtle);
  border-radius: var(--radius-md);
}

.cd-step-num {
  flex: 0 0 auto;
  display: inline-flex;
  align-items: center;
  justify-content: center;
  width: 2rem;
  height: 2rem;
  border-radius: 999px;
  background: var(--accent-primary);
  color: var(--bg-surface);
  font-weight: 700;
  font-size: 1rem;
  font-variant-numeric: tabular-nums;
}

.cd-step-body {
  flex: 1 1 auto;
  min-width: 0;
  display: flex;
  flex-direction: column;
  gap: 0.45rem;
}

.cd-step-title {
  margin: 0;
  font-size: 1.03rem;
  font-weight: 700;
  color: var(--ink-primary);
}

.cd-meta-row {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 0.45rem;
}

.cd-tag {
  display: inline-flex;
  align-items: center;
  gap: 0.3rem;
  padding: 0.22rem 0.58rem;
  background: var(--bg-surface);
  border: 1px solid var(--border-subtle);
  border-radius: var(--radius-sm);
  font-size: 0.88rem;
  font-weight: 700;
  color: var(--ink-primary);
}

/* Neutral non-interactive fee tag (U-3) */
.cd-fee-tag {
  background: var(--bg-subtle);
  border-color: var(--border-subtle);
  color: var(--ink-primary);
  font-variant-numeric: tabular-nums;
}

.cd-official-link {
  display: inline-flex;
  align-items: center;
  gap: 0.35rem;
  min-height: 44px;
  padding: 0.32rem 0.78rem;
  background: var(--bg-surface);
  border: 1.5px solid var(--accent-primary);
  border-radius: var(--radius-md);
  color: var(--accent-primary);
  font-size: 0.94rem;
  font-weight: 700;
  text-decoration: none;
  transition: background-color 140ms ease, color 140ms ease;
}

.cd-official-link:hover {
  background: var(--accent-primary);
  color: var(--bg-surface);
}

/* Automatic Proof Skip Unlock Strip */
.cd-unlock-box {
  background: var(--accent-soft);
  border: 1.5px solid var(--accent-primary);
  border-radius: var(--radius-md);
  padding: 0.85rem 0.95rem;
  display: flex;
  flex-direction: column;
  gap: 0.5rem;
}

.cd-unlock-box .cd-section-label {
  color: var(--rule-ink);
  margin-bottom: 0;
}

.cd-unlock-list {
  display: flex;
  flex-wrap: wrap;
  gap: 0.5rem;
}

.cd-unlock-chip {
  display: inline-flex;
  align-items: center;
  gap: 0.35rem;
  min-height: 44px;
  padding: 0.4rem 0.78rem;
  background: var(--bg-surface);
  border: 1.5px solid var(--accent-primary);
  border-radius: var(--radius-md);
  color: var(--ink-primary);
  font-size: 0.94rem;
  font-weight: 700;
  text-decoration: none;
  transition: background-color 140ms ease, color 140ms ease;
}

.cd-unlock-chip:hover {
  background: var(--accent-primary);
  color: var(--bg-surface);
}

/* Local Action Controls (Print, .ics Calendar, Clock Modifiers) */
.cd-tools-row {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 0.5rem;
}

.cd-btn {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  gap: 0.42rem;
  min-height: 44px;
  padding: 0.45rem 0.9rem;
  background: var(--accent-primary);
  color: var(--bg-surface);
  border: 1.5px solid var(--accent-primary);
  border-radius: var(--radius-md);
  font-family: inherit;
  font-size: 0.95rem;
  font-weight: 700;
  cursor: pointer;
  text-decoration: none;
  transition: background-color 140ms ease, border-color 140ms ease;
}

.cd-btn:hover {
  background: var(--accent-hover);
  border-color: var(--accent-hover);
  color: var(--bg-surface);
}

.cd-btn-secondary {
  background: var(--bg-surface);
  color: var(--ink-primary);
  border-color: var(--border-default);
}

.cd-btn-secondary:hover {
  background: var(--bg-subtle);
  border-color: var(--accent-primary);
  color: var(--ink-primary);
}

.cd-btn-compact {
  padding: 0.35rem 0.78rem;
  font-size: 0.92rem;
}

.cd-date-input,
.cd-inline-select {
  min-height: 44px;
  max-width: 100%;
  padding: 0.38rem 0.6rem;
  border: 1.5px solid var(--border-default);
  border-radius: var(--radius-md);
  background: var(--bg-surface);
  color: var(--ink-primary);
  font-family: inherit;
  font-size: 0.95rem;
  font-variant-numeric: tabular-nums;
}

.cd-inline-check {
  display: inline-flex;
  align-items: center;
  gap: 0.4rem;
  min-height: 44px;
  padding: 0.35rem 0.7rem;
  background: var(--bg-surface);
  border: 1.5px solid var(--border-default);
  border-radius: var(--radius-md);
  font-size: 0.92rem;
  font-weight: 700;
  cursor: pointer;
}

.cd-inline-check input {
  width: 1.15rem;
  height: 1.15rem;
  accent-color: var(--accent-primary);
}

/* Layer 2: Collapsed Legal Proof Drawer & Accordions */
.cd-details {
  margin: 0;
}

.cd-details > summary {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 0.75rem;
  min-height: 48px;
  padding: 0.6rem 0.9rem;
  background: var(--bg-surface);
  border: 1.5px solid var(--border-default);
  border-radius: var(--radius-md);
  cursor: pointer;
  font-weight: 700;
  color: var(--ink-primary);
  list-style: none;
  transition: background-color 140ms ease, border-color 140ms ease;
}

.cd-details > summary::-webkit-details-marker {
  display: none;
}

.cd-details > summary:hover {
  background: var(--bg-subtle);
  border-color: var(--accent-primary);
}

.cd-details[open] > summary {
  background: var(--bg-subtle);
  border-color: var(--accent-primary);
  border-radius: var(--radius-md) var(--radius-md) 0 0;
}

.cd-summary-label {
  display: inline-flex;
  align-items: center;
  gap: 0.55rem;
  min-width: 0;
}

.cd-chevron {
  flex: 0 0 auto;
  color: var(--ink-secondary);
  transition: transform 160ms ease, color 160ms ease;
}

.cd-details[open] > summary .cd-chevron {
  transform: rotate(180deg);
  color: var(--accent-primary);
}

.cd-details-body {
  padding: 0.9rem 1rem;
  background: var(--bg-surface);
  border: 1px solid var(--border-subtle);
  border-top: 0;
  border-radius: 0 0 var(--radius-md) var(--radius-md);
  display: flex;
  flex-direction: column;
  gap: 0.7rem;
  font-size: 0.97rem;
}

.cd-proof-list {
  margin: 0;
  padding-inline-start: 1.25rem;
  display: flex;
  flex-direction: column;
  gap: 0.55rem;
}

/* Single-URL Safety Branch Tab Switcher (WAI-ARIA tablist, RAM only) */
.cd-branch-tabs {
  display: flex;
  flex-wrap: wrap;
  gap: 0.55rem;
  margin-block-end: 1.05rem;
}

.cd-branch-pill {
  display: inline-flex;
  align-items: center;
  min-height: 44px;
  padding: 0.48rem 0.9rem;
  background: var(--bg-surface);
  border: 1.5px solid var(--border-default);
  border-radius: var(--radius-md);
  color: var(--ink-primary);
  font-family: inherit;
  font-size: 0.95rem;
  font-weight: 700;
  text-align: start;
  cursor: pointer;
  transition: background-color 140ms ease, border-color 140ms ease, box-shadow 140ms ease;
}

.cd-branch-pill:hover {
  background: var(--bg-subtle);
  border-color: var(--accent-primary);
}

.cd-branch-pill[aria-selected="true"] {
  background: var(--accent-soft);
  border: 2px solid var(--accent-primary);
  color: var(--rule-ink);
  box-shadow: var(--shadow-card);
}

.cd-branch-group[data-cd-branch-enhanced="true"] > .cd-branch-details:not([open]) {
  display: none;
}

.cd-branch-group[data-cd-branch-enhanced="true"] > .cd-branch-details > summary {
  display: none;
}

.cd-branch-group[data-cd-branch-enhanced="true"] > .cd-branch-details > .cd-details-body {
  padding: 0;
  border: 0;
  background: transparent;
}

/* Cover Slip Tear-Off Frame */
.cd-cover-slip {
  background: var(--bg-page);
  border: 1.5px dashed var(--accent-primary);
  border-radius: var(--radius-md);
  padding: 0.95rem 1.05rem;
}

.cd-cover-slip p:first-child {
  margin-top: 0;
}

.cd-cover-slip p:last-child {
  margin-bottom: 0;
}

.cd-slip-blanks {
  padding-top: 0.5rem;
  border-top: 1px solid var(--border-subtle);
  font-size: 0.92rem;
}

/* Pre-rendered Static Proof Filter Links on /bridges/ (B-1: 100% no-JS) */
.cd-filter-nav {
  border: 1px solid var(--border-subtle);
  border-radius: var(--radius-lg);
  padding: 0.95rem 1.05rem;
  margin: 0 0 1.1rem 0;
  background: var(--bg-surface);
  box-shadow: var(--shadow-card);
}

.cd-filter-title {
  margin: 0 0 0.55rem 0;
  font-size: 0.96rem;
  font-weight: 700;
  color: var(--ink-primary);
}

.cd-check-grid {
  display: flex;
  flex-wrap: wrap;
  gap: 0.5rem;
}

.cd-filter-pill {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  gap: 0.4rem;
  min-height: 44px;
  min-width: 44px;
  padding: 0.4rem 0.82rem;
  background: var(--bg-surface);
  border: 1.5px solid var(--border-default);
  border-radius: var(--radius-md);
  color: var(--ink-primary);
  font-size: 0.95rem;
  font-weight: 700;
  text-decoration: none;
  transition: background-color 140ms ease, border-color 140ms ease;
}

.cd-filter-pill:hover {
  background: var(--bg-subtle);
  border-color: var(--accent-primary);
}

.cd-filter-pill[aria-current="page"] {
  background: var(--accent-soft);
  border: 2px solid var(--accent-primary);
  color: var(--rule-ink);
}

.cd-status-row {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  justify-content: space-between;
  gap: 0.6rem;
  margin-block-end: 0.85rem;
}

.cd-status-row .cd-section-label {
  margin: 0;
}

/* Stacked Cards & Deep-Link Highlights */
.cd-card-stack {
  display: flex;
  flex-direction: column;
  gap: 1.1rem;
}

.cd-card {
  background: var(--bg-surface);
  border: 1px solid var(--border-subtle);
  border-radius: var(--radius-lg);
  box-shadow: var(--shadow-card);
  padding: 1.05rem 1.15rem;
  display: flex;
  flex-direction: column;
  gap: 0.65rem;
}

.cd-card + .cd-card,
.cd-card-stack + .cd-card {
  margin-block-start: 1.1rem;
}

.cd-card-stack > .cd-card {
  margin-block-start: 0;
}

.cd-card[id],
.cd-toc-target[id] {
  scroll-margin-top: 1.5rem;
}

.cd-card[id]:target {
  border: 2px solid var(--accent-primary);
  box-shadow: 0 0 0 4px var(--accent-soft);
}

.cd-hidden {
  display: none;
}

.cd-sr-only {
  position: fixed;
  width: 1px;
  height: 1px;
  padding: 0;
  margin: -1px;
  overflow: hidden;
  clip-path: inset(50%);
  white-space: nowrap;
  border: 0;
}

/* Answer recap label & Start over link */
.cd-chip-label {
  font-size: 0.92rem;
  font-weight: 700;
  color: var(--ink-secondary);
}

.cd-chip-reset {
  display: inline-flex;
  align-items: center;
  min-height: 44px;
  padding: 0.25rem 0.5rem;
  font-size: 0.92rem;
  font-weight: 700;
  color: var(--accent-primary);
}

/* Informational recurring schedule (non-computable cycle) */
.cd-schedule-box {
  background: var(--bg-subtle);
  border: 1px solid var(--border-subtle);
  border-inline-start: 4px solid var(--accent-primary);
  border-radius: var(--radius-md);
  padding: 0.65rem 0.9rem;
  font-size: 0.95rem;
  color: var(--ink-primary);
}

.cd-schedule-box p {
  margin: 0;
}

/* Pass-level human fallback & inline disclaimer (visible on screen & in print) */
.cd-pass-footer {
  padding-block-start: 0.85rem;
  border-block-start: 1px solid var(--border-subtle);
  display: flex;
  flex-direction: column;
  gap: 0.4rem;
  font-size: 0.92rem;
  color: var(--ink-secondary);
}

.cd-pass-help {
  margin: 0;
  color: var(--ink-primary);
}

.cd-pass-help a {
  font-weight: 700;
}

.cd-pass-disclaimer {
  margin: 0;
  font-size: 0.88rem;
  color: var(--ink-secondary);
}

.cd-copy-status {
  font-size: 0.92rem;
  font-weight: 700;
  color: var(--rule-ink);
}

.cd-copy-status:empty {
  display: none;
}

/* Open rules in-page table of contents */
.cd-toc {
  background: var(--bg-surface);
  border: 1px solid var(--border-subtle);
  border-radius: var(--radius-md);
  padding: 0.8rem 1rem;
  margin-block-end: 1.15rem;
}

.cd-toc-title {
  margin: 0 0 0.45rem 0;
  font-size: 0.92rem;
  font-weight: 700;
  color: var(--ink-secondary);
}

.cd-toc-list {
  list-style: none;
  margin: 0;
  padding: 0;
  display: flex;
  flex-wrap: wrap;
  gap: 0.45rem 0.85rem;
}

.cd-toc-list a {
  display: inline-flex;
  align-items: center;
  min-height: 44px;
  font-size: 0.94rem;
  font-weight: 700;
}

/* Printable 1-page Helper Flyer + Inline SVG QR Code */
.cd-flyer {
  background: var(--bg-surface);
  border: 2px solid var(--accent-primary);
  border-radius: var(--radius-lg);
  padding: clamp(0.75rem, 3.5vw, 1.35rem);
  display: flex;
  flex-direction: column;
  gap: 1rem;
}

.cd-flyer-head {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  justify-content: space-between;
  gap: 1rem;
  padding-block-end: 0.9rem;
  border-block-end: 2px solid var(--border-subtle);
}

.cd-flyer-title-wrap {
  flex: 1 1 14rem;
  min-width: 0;
}

.cd-flyer-url {
  margin: 0.35rem 0 0 0;
  font-size: 1.2rem;
  font-weight: 700;
  color: var(--accent-primary);
}

.cd-qr-box {
  flex: 0 1 auto;
  max-width: 100%;
  display: flex;
  flex-direction: column;
  align-items: center;
  gap: 0.25rem;
  padding: 0.45rem;
  background: var(--bg-surface);
  border: 1.5px solid var(--border-strong);
  border-radius: var(--radius-md);
}

.cd-qr-svg {
  display: block;
  width: 132px;
  height: 132px;
  max-width: 100%;
}

.cd-qr-caption {
  margin: 0;
  font-size: 0.84rem;
  font-weight: 700;
  color: var(--ink-primary);
  text-align: center;
  overflow-wrap: anywhere;
}

.cd-flyer-grid {
  list-style: none;
  margin: 0;
  padding: 0;
  display: grid;
  grid-template-columns: minmax(0, 1fr);
  gap: 0.65rem;
}

@media (min-width: 34rem) {
  .cd-flyer-grid {
    grid-template-columns: repeat(2, minmax(0, 1fr));
  }
}

.cd-flyer-item {
  background: var(--bg-page);
  border: 1px solid var(--border-subtle);
  border-radius: var(--radius-md);
  padding: 0.7rem 0.85rem;
}

.cd-flyer-item h2 {
  font-size: 1.05rem;
  margin: 0 0 0.2rem 0;
}

.cd-flyer-item p {
  margin: 0;
  font-size: 0.92rem;
  color: var(--ink-secondary);
}

/* Overflow hardening for 320px/360px + 200% text zoom */
.cd-pass,
.cd-card,
.cd-details-body,
.cd-footer,
.cd-helper-callout,
.cd-flyer {
  overflow-wrap: anywhere;
}

/* Responsive comparison list (zero horizontal table overflow at 320px) */
.cd-compare-list {
  list-style: none;
  margin: 0;
  padding: 0;
  display: grid;
  grid-template-columns: 1fr;
  gap: 0.75rem;
}

.cd-compare-item {
  background: var(--bg-page);
  border: 1px solid var(--border-subtle);
  border-radius: var(--radius-md);
  padding: 0.8rem 0.95rem;
}

.cd-footer {
  margin-block-start: 2.2rem;
  padding-block-start: 1rem;
  border-block-start: 1px solid var(--border-subtle);
  font-size: 0.92rem;
  color: var(--ink-secondary);
  display: flex;
  flex-direction: column;
  gap: 0.45rem;
}

.cd-footer p {
  margin: 0;
}

.cd-footer-links {
  display: flex;
  flex-wrap: wrap;
  gap: 0.5rem 0.85rem;
}

.cd-footer-links a {
  display: inline-flex;
  align-items: center;
  min-height: 44px;
  font-weight: 700;
}

.cd-build-stamp {
  font-size: 0.84rem;
  color: var(--ink-secondary);
  font-variant-numeric: tabular-nums;
}

/* Forced-colors: preserve solid/dashed/double/dotted border styles on .cd-auth-pill (X-1) */
@media (forced-colors: active) {
  .cd-tile,
  .cd-pass,
  .cd-card,
  .cd-btn,
  .cd-exit-btn,
  .cd-details > summary,
  .cd-branch-pill,
  .cd-filter-pill,
  .cd-schedule-box,
  .cd-helper-callout,
  .cd-toc,
  .cd-flyer {
    border: 2px solid ButtonText;
  }
  .cd-auth-pill {
    border-color: ButtonText;
  }
  .cd-nav a[aria-current="page"],
  .cd-branch-pill[aria-selected="true"],
  .cd-filter-pill[aria-current="page"],
  .cd-card[id]:target {
    border: 2px solid Highlight;
  }
  :focus-visible {
    outline: 3px solid Highlight;
  }
}

@media (prefers-reduced-motion: reduce) {
  *,
  *::before,
  *::after {
    scroll-behavior: auto;
    transition: none;
    animation: none;
  }
}

/* Print stylesheet: preserves official URLs, computed deadlines, answers, pass disclaimer, and citations (P-1, P-2) */
@media print {
  body {
    background: #FFFFFF;
    color: #000000;
    font-size: 11pt;
  }
  .cd-header,
  .cd-nav,
  .cd-exit-bar,
  .cd-back-link,
  .cd-tools-row,
  .cd-branch-tabs,
  .cd-filter-nav,
  .cd-footer,
  .cd-no-print {
    display: none !important;
  }
  .cd-official-link {
    border: 0;
    padding: 0;
    min-height: 0;
    color: #000000;
    text-decoration: underline;
  }
  .cd-official-link::after {
    content: " (" attr(href) ")";
    font-weight: 400;
    font-size: 9.5pt;
    word-break: break-all;
  }
  .cd-answer-chip {
    border: 1px solid #000000;
    min-height: 0;
    padding: 0.15rem 0.5rem;
    color: #000000;
    text-decoration: none;
  }
  .cd-pass,
  .cd-cover-slip,
  .cd-flyer {
    border: 2px solid #000000;
    box-shadow: none;
    break-inside: avoid;
  }
  .cd-flyer-grid {
    grid-template-columns: repeat(2, minmax(0, 1fr));
  }
}
`;
