import type {
  ChannelId,
  ConceptMap,
  DecisionMode,
  EvaluationResult,
  FactEntry,
  LegalBridge,
  RuleWorkflow,
  TriageQuestion,
} from "../engine/types.js";
import { renderIcon, renderNoticeMatcherSvg } from "./icons.js";

const REPO_URL = "https://github.com/radiofreelove/civicdesk";

export function esc(str: string): string {
  return str
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;")
    .replace(/"/g, "&quot;")
    .replace(/'/g, "&#39;");
}

const AUTHORITY_META: Record<
  DecisionMode,
  { label: string; icon: string; css: string }
> = {
  rule_bound: {
    label: "Written rule",
    icon: "check",
    css: "cd-auth-rule_bound",
  },
  judgment_bound: {
    label: "Agency decides",
    icon: "scale",
    css: "cd-auth-judgment_bound",
  },
  in_court: {
    label: "Rule in court",
    icon: "alert",
    css: "cd-auth-in_court",
  },
  local_varies: {
    label: "Local rule varies",
    icon: "pin",
    css: "cd-auth-local_varies",
  },
};

const CHANNEL_META: Record<ChannelId, { label: string; icon: string }> = {
  online: { label: "Online", icon: "globe" },
  phone_711: { label: "Phone / 711", icon: "phone" },
  mail: { label: "Mail", icon: "mail" },
  in_person: { label: "In person", icon: "building" },
};

export function renderAuthorityPill(mode: DecisionMode): string {
  const m = AUTHORITY_META[mode];
  return `<span class="cd-auth-pill ${m.css}">${renderIcon(m.icon, "cd-icon-sm")}<span>${esc(m.label)}</span></span>`;
}

function renderDetailsSummary(iconName: string, labelHtml: string): string {
  return `<summary><span class="cd-summary-label">${renderIcon(iconName, "cd-icon-sm")}<span>${labelHtml}</span></span>${renderIcon("chevron_down", "cd-icon-sm cd-chevron")}</summary>`;
}

function buildMismatchUrl(params: {
  routePath: string;
  workflowId?: string;
  lastVerified?: string;
  citation?: string;
}): string {
  const q = new URLSearchParams();
  q.set("template", "rule-mismatch.yml");
  q.set(
    "title",
    params.workflowId
      ? `Rule mismatch: ${params.workflowId}`
      : `Rule mismatch: ${params.routePath}`
  );
  const wfValue = params.workflowId
    ? `${params.workflowId} (${params.routePath}${params.lastVerified ? `, verified ${params.lastVerified}` : ""})`
    : params.routePath;
  q.set("workflow", wfValue);
  if (params.citation) {
    q.set("citation", params.citation);
  }
  return `${REPO_URL}/issues/new?${q.toString()}`;
}

type NavKey = "topics" | "bridges" | "open" | "about" | "none";

function navKeyForRoute(routePath: string): NavKey {
  if (routePath === "/" || routePath.startsWith("/or/")) return "topics";
  if (routePath.startsWith("/bridges/")) return "bridges";
  if (routePath.startsWith("/open/")) return "open";
  if (routePath.startsWith("/about/")) return "about";
  return "none";
}

interface LayoutOptions {
  title: string;
  description: string;
  safetySensitive: boolean;
  surface: "front-door" | "question" | "action-pass" | "reference";
  routePath: string;
  bodyHtml: string;
}

export function renderLayout(opts: LayoutOptions): string {
  const activeNav = navKeyForRoute(opts.routePath);
  const navItems: Array<{ key: NavKey; href: string; label: string }> = [
    { key: "topics", href: "/", label: "Topics" },
    { key: "bridges", href: "/bridges/", label: "Reuse 1 letter" },
    { key: "open", href: "/open/", label: "Open rules" },
    { key: "about", href: "/about/", label: "About" },
  ];

  const navHtml = navItems
    .map(
      (item) =>
        `<a href="${item.href}"${activeNav === item.key ? ' aria-current="page"' : ""}>${item.label}</a>`
    )
    .join("\n        ");

  const exitSkip = opts.safetySensitive
    ? `<a class="cd-skip" href="https://www.weather.gov" rel="nofollow noreferrer">Exit this page now</a>`
    : "";

  const exitBar = opts.safetySensitive
    ? `<aside class="cd-exit-bar" aria-label="Quick exit">
        <p class="cd-exit-hint">Need to leave fast? Press <strong>Shift</strong> three times or use this button.</p>
        <a class="cd-exit-btn" data-cd-exit="true" href="https://www.weather.gov" rel="nofollow noreferrer">${renderIcon("shield", "cd-icon-sm")}<span>Exit this page</span></a>
      </aside>`
    : "";

  const footerMismatchUrl = buildMismatchUrl({ routePath: opts.routePath });

  return `<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <meta name="description" content="${esc(opts.description)}">
  <meta name="referrer" content="no-referrer">
  <title>${esc(opts.title)} — CivicDesk</title>
  <link rel="stylesheet" href="/assets/site.css">
</head>
<body>
  <div class="cd-skip-links">
    <a class="cd-skip" href="#main-content">Skip to main content</a>
    ${exitSkip}
  </div>
  <div class="cd-shell">
    <header class="cd-header">
      <a class="cd-brand" href="/">
        <span class="cd-brand-mark" aria-hidden="true">${renderIcon("check", "cd-icon-sm")}</span>
        <span>CivicDesk</span>
      </a>
      <nav class="cd-nav" aria-label="Primary">
        ${navHtml}
      </nav>
    </header>
    ${exitBar}
    <main id="main-content" data-cd-surface="${opts.surface}">
      ${opts.bodyHtml}
    </main>
    <footer class="cd-footer">
      <p>Independent public-interest rules. Not a government agency or legal advice. Zero cookies or tracking.</p>
      <div class="cd-footer-links">
        <a href="/v1/index.json">JSON API</a>
        <a href="/llms.txt">AI rules (llms.txt)</a>
        <a href="${esc(footerMismatchUrl)}">Report mismatch (opens GitHub)</a>
      </div>
    </footer>
  </div>
  <script src="/assets/app.js" defer></script>
</body>
</html>
`;
}

export function renderHomePage(workflows: RuleWorkflow[]): string {
  const tiles = workflows
    .filter((w) => !w.abstract)
    .map(
      (w) => `<a class="cd-tile" href="/${esc(w.slug)}/">
        <span class="cd-tile-icon">${renderIcon(w.icon)}</span>
        <span class="cd-tile-body">
          <span class="cd-tile-title">${esc(w.short_title)}</span>
          <span class="cd-tile-cue">${esc(w.home_cue ?? w.jurisdiction_label)}</span>
        </span>
        <span class="cd-tile-arrow">${renderIcon("arrow_right", "cd-icon-sm")}</span>
      </a>`
    )
    .join("\n");

  const body = `
    <p class="cd-context-pill">${renderIcon("pin", "cd-icon-sm")}<span>Oregon &middot; Verified Nov 2026</span></p>
    <h1>Get clear next steps.</h1>
    <p class="cd-lead">Pick a topic. Zero data saved.</p>
    <div class="cd-tile-grid">
      ${tiles}
      <a class="cd-tile cd-tile-wide" href="/bridges/">
        <span class="cd-tile-icon">${renderIcon("key")}</span>
        <span class="cd-tile-body">
          <span class="cd-tile-title">Reuse one benefit letter</span>
          <span class="cd-tile-cue">Skip repeat checks and fees</span>
        </span>
        <span class="cd-tile-arrow">${renderIcon("arrow_right", "cd-icon-sm")}</span>
      </a>
    </div>
  `;

  return renderLayout({
    title: "Clear next steps for government rules",
    description:
      "Ultra-simple visual guides to Oregon benefits, renters' rights, and ID records backed by open machine-readable law.",
    safetySensitive: false,
    surface: "front-door",
    routePath: "/",
    bodyHtml: body,
  });
}

export function renderQuestionPage(params: {
  workflow: RuleWorkflow;
  question: TriageQuestion;
  stepNumber: number;
  totalSteps: number;
  backHref: string;
  optionHrefs: Map<string, string>;
  routePath: string;
}): string {
  const {
    workflow,
    question,
    stepNumber,
    totalSteps,
    backHref,
    optionHrefs,
    routePath,
  } = params;

  const backLabel = stepNumber === 1 ? "All Oregon topics" : "Back";

  const cards = question.options
    .map((opt) => {
      const href = optionHrefs.get(opt.value) ?? "/";
      const cueHtml = opt.cue
        ? `<span class="cd-tile-cue">${esc(opt.cue)}</span>`
        : "";
      return `<a class="cd-tile" href="${esc(href)}">
        <span class="cd-tile-icon">${renderIcon(opt.icon)}</span>
        <span class="cd-tile-body">
          <span class="cd-tile-title">${esc(opt.label)}</span>
          ${cueHtml}
        </span>
        <span class="cd-tile-arrow">${renderIcon("arrow_right", "cd-icon-sm")}</span>
      </a>`;
    })
    .join("\n");

  const body = `
    <div class="cd-step-meta">
      <a class="cd-back-link" href="${esc(backHref)}">${renderIcon("arrow_left", "cd-icon-sm")}<span>${backLabel}</span></a>
      <span class="cd-step-badge">Step ${stepNumber} of ${totalSteps}</span>
    </div>
    <h1>${esc(question.prompt)}</h1>
    <div class="cd-tile-grid">
      ${cards}
    </div>
  `;

  return renderLayout({
    title: `${workflow.short_title} — Step ${stepNumber}`,
    description: question.prompt,
    safetySensitive: workflow.safety_sensitive,
    surface: "question",
    routePath,
    bodyHtml: body,
  });
}

export interface AnswerChip {
  label: string;
  editHref: string;
}

export function renderActionPassBlock(params: {
  workflow: RuleWorkflow;
  evaluation: EvaluationResult;
  chips: AnswerChip[];
  headingTag?: "h1" | "h2";
  passId: string;
  standalone: boolean;
  routePath: string;
  showBackToTopics?: boolean;
  sectionLabel?: string;
}): string {
  const {
    workflow,
    evaluation,
    chips,
    headingTag = "h1",
    passId,
    standalone,
    routePath,
    showBackToTopics = false,
    sectionLabel,
  } = params;

  const backBarHtml =
    standalone && showBackToTopics
      ? `<div class="cd-step-meta cd-no-print">
          <a class="cd-back-link" href="/">${renderIcon("arrow_left", "cd-icon-sm")}<span>All Oregon topics</span></a>
        </div>`
      : "";

  const chipsHtml =
    chips.length > 0
      ? `<nav class="cd-chip-row cd-no-print" aria-label="Your choices">
          ${chips
            .map(
              (ch) =>
                `<a class="cd-answer-chip" href="${esc(ch.editHref)}">${renderIcon("check", "cd-icon-sm")}<span>${esc(ch.label)}</span></a>`
            )
            .join("")}
        </nav>`
      : "";

  const noticeHtml =
    workflow.notice_matcher && evaluation.clocks.length > 0
      ? `<div class="cd-notice-box">
          ${renderNoticeMatcherSvg(workflow.notice_matcher.highlight_label)}
          <p class="cd-notice-text"><strong>${esc(workflow.notice_matcher.title)}:</strong> ${esc(workflow.notice_matcher.hint)}</p>
        </div>`
      : "";

  const clocksHtml =
    evaluation.clocks.length > 0
      ? evaluation.clocks
          .slice(0, 1)
          .map((clk, idx) => {
            const inputId = `cd-date-${passId}-${idx}`;
            return `<div class="cd-clock-box">
              <p class="cd-section-label">Key deadline</p>
              <ol class="cd-clock-track">
                <li class="cd-clock-node"><strong>1. Start</strong>${esc(clk.start_label)}</li>
                <li class="cd-clock-node"><strong>2. Deadline</strong>${esc(clk.deadline_label)}</li>
                <li class="cd-clock-node"><strong>3. After</strong>${esc(clk.after_label)}</li>
              </ol>
              <p class="cd-clock-note">${esc(clk.consequence)}</p>
              <div class="cd-tools-row cd-no-print">
                <label class="cd-date-label" for="${esc(inputId)}">Start date</label>
                <input class="cd-date-input" id="${esc(inputId)}" type="date" data-cd-date-input="true" data-ics-days="${clk.days}" data-ics-unit="${clk.unit}">
                <button class="cd-btn cd-btn-secondary cd-today-btn" type="button" data-cd-use-today="${esc(inputId)}">Use today</button>
                <button class="cd-btn cd-btn-secondary" type="button" data-cd-ics-btn="true" data-date-input="${esc(inputId)}" data-ics-title="${esc(clk.ics_title)}" data-ics-days="${clk.days}" data-ics-unit="${clk.unit}" data-ics-note="${esc(clk.consequence)}">${renderIcon("calendar", "cd-icon-sm")}<span>Save reminder (.ics)</span></button>
              </div>
              <p class="cd-deadline-preview cd-no-print" data-cd-deadline-preview="${esc(inputId)}" aria-live="polite"></p>
            </div>`;
          })
          .join("")
      : "";

  const hasProofItems =
    evaluation.proof_required.length > 0 ||
    evaluation.proof_choice_groups.length > 0;

  const requiredProofHtml = evaluation.proof_required
    .map(
      (p) =>
        `<span class="cd-proof-chip">${renderIcon(p.icon, "cd-icon-sm")}<span>${esc(p.label)}</span></span>`
    )
    .join("");

  const choiceGroupsHtml = evaluation.proof_choice_groups
    .map(
      (group) =>
        `<div class="cd-proof-choice-group" role="group" aria-label="Choose one acceptable proof">${group
          .map(
            (p) =>
              `<span class="cd-proof-chip">${renderIcon(p.icon, "cd-icon-sm")}<span>${esc(p.label)}</span></span>`
          )
          .join(`<span class="cd-or-pill">or</span>`)}</div>`
    )
    .join("");

  const proofHtml = hasProofItems
    ? `<div class="cd-pass-section">
        <p class="cd-section-label">What you need</p>
        <div class="cd-proof-row">
          ${requiredProofHtml}
          ${choiceGroupsHtml}
        </div>
      </div>`
    : "";

  const shieldHtml =
    evaluation.oververification_warnings.length > 0
      ? `<div class="cd-shield-box">
          <strong>Proof check:</strong> ${esc(evaluation.oververification_warnings[0])}
        </div>`
      : "";

  const stepsHtml = `<div class="cd-pass-section">
    <ol class="cd-steps">
      ${evaluation.matched_criteria
        .map((c, idx) => {
          const channels = c.action_step.channels
            .map((ch) => {
              const cm = CHANNEL_META[ch];
              return `<span class="cd-tag">${renderIcon(cm.icon, "cd-icon-sm")}<span>${esc(cm.label)}</span></span>`;
            })
            .join("");
          const officialLabel = c.action_step.official_label ?? "Official site";
          return `<li class="cd-step-item">
            <span class="cd-step-num" aria-hidden="true">${idx + 1}</span>
            <div class="cd-step-body">
              <p class="cd-step-title">${esc(c.action_step.label)}</p>
              <div class="cd-meta-row">
                <span class="cd-tag cd-fee-tag">${esc(c.action_step.fee_label)}</span>
                ${channels}
                <a class="cd-official-link cd-no-print" href="${esc(c.action_step.official_url)}">${renderIcon("globe", "cd-icon-sm")}<span>${esc(officialLabel)}</span></a>
              </div>
            </div>
          </li>`;
        })
        .join("")}
    </ol>
  </div>`;

  const unlocksHtml =
    evaluation.unlocked_bridges.length > 0
      ? `<div class="cd-unlock-box">
          <p class="cd-section-label">Unlocks with your letter</p>
          <div class="cd-unlock-list">
            ${evaluation.unlocked_bridges
              .map(
                (b) =>
                  `<a class="cd-unlock-chip" href="/bridges/#${esc(b.bridge_id)}">${renderIcon("key", "cd-icon-sm")}<span>${esc(b.unlock_chip)}</span></a>`
              )
              .join("")}
          </div>
        </div>`
      : "";

  const coverNotes = evaluation.matched_criteria
    .map((c) => c.action_step.cover_slip_note)
    .filter((n): n is string => Boolean(n));

  const coverSlipDetails =
    coverNotes.length > 0
      ? `<details class="cd-details" data-cd-cover-details="true">
          ${renderDetailsSummary("document", "Printable legal cover slip")}
          <div class="cd-details-body">
            <div class="cd-cover-slip">
              <p><strong>Attach this slip to your notice or letter:</strong></p>
              ${coverNotes.map((n) => `<p>${esc(n)}</p>`).join("")}
              <p>Verified ${esc(workflow.last_verified)} via CivicDesk (${esc(workflow.workflow_id)}).</p>
            </div>
            <div class="cd-tools-row cd-no-print">
              <button class="cd-btn" type="button" data-cd-print="true">${renderIcon("document", "cd-icon-sm")}<span>Print this pass</span></button>
            </div>
          </div>
        </details>`
      : "";

  const primaryCite = evaluation.matched_criteria[0]?.cite;
  const mismatchUrl = buildMismatchUrl({
    routePath,
    workflowId: workflow.workflow_id,
    lastVerified: workflow.last_verified,
    citation: primaryCite,
  });

  const proofDrawer = `<details class="cd-details">
    ${renderDetailsSummary("scale", "Law, dates &amp; official links")}
    <div class="cd-details-body">
      <p>Effective from ${esc(workflow.effective_from)}. Last verified ${esc(workflow.last_verified)}.</p>
      <ul class="cd-proof-list">
        ${evaluation.matched_criteria
          .map((c) => {
            const disc = c.discretion
              ? ` Discretion: ${esc(c.discretion.authority_holder)} (${esc(c.discretion.bounds)}).`
              : "";
            return `<li><strong>${esc(c.cite)}</strong> (${esc(c.authority_layer)}): ${esc(c.verification.legally_sufficient)}${disc} <a href="${esc(c.source_url)}">Primary source</a></li>`;
          })
          .join("")}
      </ul>
      <p><a href="${esc(mismatchUrl)}">Agency disagreed or asked for extra paper? Report a rule mismatch (opens GitHub)</a></p>
    </div>
  </details>`;

  const headingMarkup = `<${headingTag}>${esc(workflow.short_title)}</${headingTag}>`;
  const ariaSection = sectionLabel ?? `${workflow.short_title} action pass`;

  return `${backBarHtml}${standalone ? chipsHtml : ""}
    <section class="cd-pass" aria-label="${esc(ariaSection)}">
      <div class="cd-pass-head">
        ${headingMarkup}
        ${renderAuthorityPill(evaluation.primary_decision_mode)}
      </div>
      ${noticeHtml}
      ${clocksHtml}
      ${proofHtml}
      ${shieldHtml}
      ${stepsHtml}
      ${unlocksHtml}
      ${coverSlipDetails}
      ${proofDrawer}
    </section>`;
}

export function renderActionPassPage(params: {
  workflow: RuleWorkflow;
  evaluation: EvaluationResult;
  chips: AnswerChip[];
  passId: string;
  routePath: string;
  showBackToTopics?: boolean;
}): string {
  return renderLayout({
    title: `${params.workflow.short_title} — Your Action Pass`,
    description: params.workflow.summary_line,
    safetySensitive: params.workflow.safety_sensitive,
    surface: "action-pass",
    routePath: params.routePath,
    bodyHtml: renderActionPassBlock({
      ...params,
      headingTag: "h1",
      standalone: true,
    }),
  });
}

/**
 * Safety-sensitive workflows render on a single neutral-slug page with zero
 * URL query-string state so choices never leak into shared browser history.
 */
export function renderSafetySinglePage(params: {
  workflow: RuleWorkflow;
  passes: Array<{ label: string; passId: string; evaluation: EvaluationResult }>;
  routePath: string;
}): string {
  const { workflow, passes, routePath } = params;

  if (passes.length === 1) {
    return renderActionPassPage({
      workflow,
      evaluation: passes[0].evaluation,
      chips: [],
      passId: passes[0].passId,
      routePath,
      showBackToTopics: true,
    });
  }

  const blocks = passes
    .map(
      (p, idx) => `<details class="cd-details cd-branch-details" data-cd-branch-item="${idx}" data-branch-label="${esc(p.label)}"${idx === 0 ? " open" : ""}>
        ${renderDetailsSummary(workflow.icon, esc(p.label))}
        <div class="cd-details-body">
          ${renderActionPassBlock({
            workflow,
            evaluation: p.evaluation,
            chips: [],
            headingTag: "h2",
            passId: p.passId,
            standalone: false,
            routePath,
            sectionLabel: p.label,
          })}
        </div>
      </details>`
    )
    .join("\n");

  const body = `
    <div class="cd-step-meta cd-no-print">
      <a class="cd-back-link" href="/">${renderIcon("arrow_left", "cd-icon-sm")}<span>All Oregon topics</span></a>
    </div>
    <h1>${esc(workflow.short_title)}</h1>
    <p class="cd-lead"><strong>Privacy note:</strong> All options stay on this one page so what you tap never appears in your browser address bar or history.</p>
    <div class="cd-card-stack cd-branch-group" data-cd-branch-group="true">
      ${blocks}
    </div>
  `;

  return renderLayout({
    title: workflow.short_title,
    description: workflow.summary_line,
    safetySensitive: true,
    surface: "reference",
    routePath,
    bodyHtml: body,
  });
}

export function renderBridgesPage(bridges: LegalBridge[]): string {
  const proofOptions = [
    { id: "medicaid", label: "OHP / Medicaid" },
    { id: "snap", label: "SNAP (food)" },
    { id: "tanf", label: "TANF" },
    { id: "ssi", label: "SSI" },
    { id: "wic", label: "WIC" },
    { id: "liheap", label: "LIHEAP (heat)" },
  ];

  const cards = bridges
    .map((b) => {
      const skipType =
        b.rung === 6 ? "Automatic data match" : "Automatic proof skip";
      return `<article class="cd-card" id="${esc(b.bridge_id)}" data-bridge-proofs="${esc(b.from_proofs.join(","))}">
        <div class="cd-pass-head">
          <h2>${esc(b.to_label)}</h2>
          ${renderAuthorityPill(b.decision_mode)}
        </div>
        <p class="cd-clock-note"><strong>${skipType}:</strong> ${esc(b.from_label)} &rarr; ${esc(b.friction_bypassed)}</p>
        ${
          b.oververification_warning
            ? `<div class="cd-shield-box"><strong>Proof check:</strong> ${esc(b.oververification_warning)}</div>`
            : ""
        }
        <details class="cd-details" data-cd-cover-details="true">
          ${renderDetailsSummary("document", "Printable legal cover slip &amp; source")}
          <div class="cd-details-body">
            <div class="cd-cover-slip">
              <p>${esc(b.cover_slip_text)}</p>
              <p><strong>Law:</strong> <a href="${esc(b.source_url)}">${esc(b.cite)}</a> (verified ${esc(b.last_verified)})</p>
            </div>
            ${b.status_note ? `<p><strong>Note:</strong> ${esc(b.status_note)}</p>` : ""}
            <div class="cd-tools-row cd-no-print">
              <button class="cd-btn cd-btn-secondary" type="button" data-cd-print="true">${renderIcon("document", "cd-icon-sm")}<span>Print slip</span></button>
            </div>
          </div>
        </details>
      </article>`;
    })
    .join("\n");

  const body = `
    <h1>Reuse one letter across agencies.</h1>
    <p class="cd-lead">Select letters you already have to see which income checks and fees you can skip. Nothing leaves your screen.</p>
    <fieldset class="cd-filter-fieldset cd-no-print">
      <legend>Letters you already hold</legend>
      <div class="cd-check-grid">
        ${proofOptions
          .map(
            (opt) => `<label class="cd-check-label">
              <input type="checkbox" value="${esc(opt.id)}" data-cd-proof-filter="true">
              <span>${esc(opt.label)}</span>
            </label>`
          )
          .join("")}
      </div>
    </fieldset>
    <div class="cd-status-row">
      <p id="cd-bridge-status" class="cd-section-label" aria-live="polite">Showing all ${bridges.length} legal bridges.</p>
      <button type="button" class="cd-btn cd-btn-secondary cd-btn-compact cd-hidden cd-no-print" data-cd-filter-reset="true">Clear selection</button>
    </div>
    <div class="cd-card-stack">
      ${cards}
    </div>
  `;

  return renderLayout({
    title: "Reuse One Letter — Automatic Proof Skips",
    description:
      "Verified statutory deeming, adjunct eligibility, and automatic renewal bridges across Medicaid, SNAP, WIC, HUD housing, weatherization, and Oregon courts.",
    safetySensitive: false,
    surface: "reference",
    routePath: "/bridges/",
    bodyHtml: body,
  });
}

export function renderOpenRulesPage(params: {
  facts: FactEntry[];
  concepts: ConceptMap[];
  workflowCount: number;
  caseCount: number;
}): string {
  const { facts, concepts, workflowCount, caseCount } = params;

  const conceptBlocks = concepts
    .map(
      (c) => `<article class="cd-card">
        <h2>${esc(c.label)} across programs</h2>
        <p class="cd-clock-note">${esc(c.summary)}</p>
        <ul class="cd-compare-list">
          ${c.programs
            .map(
              (p) => `<li class="cd-compare-item">
                <h3>${esc(p.program_name)}</h3>
                <p class="cd-clock-note">${esc(p.definition)}</p>
                <p class="cd-clock-note"><strong>Window:</strong> ${esc(p.window)} &middot; <a href="${esc(p.source_url)}">${esc(p.cite)}</a></p>
              </li>`
            )
            .join("")}
        </ul>
      </article>`
    )
    .join("\n");

  const factBlocks = facts
    .map(
      (f) => `<li class="cd-compare-item">
        <h3>${esc(f.label)}</h3>
        <p class="cd-clock-note">${esc(f.plain_description)}</p>
        <p class="cd-clock-note"><strong>Source:</strong> <a href="${esc(f.authoritative_source.url)}">${esc(f.authoritative_source.agency)}</a> &middot; <strong>Type:</strong> ${esc(f.volatility.replace("_", " "))}</p>
      </li>`
    )
    .join("\n");

  const body = `
    <h1>Open rules, tests &amp; reconciliation</h1>
    <p class="cd-lead">${workflowCount} compiled workflows verified by ${caseCount} automated conformance scenarios. Free for agencies, legal aid, and AI assistants.</p>
    <div class="cd-tile-grid">
      <a class="cd-tile" href="/v1/index.json">
        <span class="cd-tile-icon">${renderIcon("document")}</span>
        <span class="cd-tile-body">
          <span class="cd-tile-title">Static JSON index</span>
          <span class="cd-tile-cue">/v1/index.json</span>
        </span>
        <span class="cd-tile-arrow">${renderIcon("arrow_right", "cd-icon-sm")}</span>
      </a>
      <a class="cd-tile" href="/llms.txt">
        <span class="cd-tile-icon">${renderIcon("spark")}</span>
        <span class="cd-tile-body">
          <span class="cd-tile-title">AI rules guide</span>
          <span class="cd-tile-cue">/llms.txt</span>
        </span>
        <span class="cd-tile-arrow">${renderIcon("arrow_right", "cd-icon-sm")}</span>
      </a>
    </div>
    <section class="cd-card-stack" aria-label="Cross-program reconciliation maps">
      ${conceptBlocks}
    </section>
    <section class="cd-card" aria-label="Zero-PII authoritative fact catalog">
      <h2>Authoritative fact catalog (zero PII)</h2>
      <ul class="cd-compare-list">
        ${factBlocks}
      </ul>
    </section>
  `;

  return renderLayout({
    title: "Open Rules, Reconciliation & Conformance API",
    description:
      "Searchlight Pillars 1-4 compiled into open static JSON: layered rules, zero-PII fact catalog, reconciliation maps, and executable conformance suites.",
    safetySensitive: false,
    surface: "reference",
    routePath: "/open/",
    bodyHtml: body,
  });
}

export function renderAboutPage(): string {
  const body = `
    <h1>Public charter &amp; clean-slate rebuild</h1>
    <p class="cd-lead">CivicDesk rebuilt from scratch around the Searchlight Institute framework for integrated government delivery.</p>
    <div class="cd-card-stack">
      <article class="cd-card">
        <h2>Why we started over</h2>
        <p class="cd-clock-note">Better websites do not fix conflicting rules underneath. Following Marina Nitze and Amira Boland's <a href="https://www.searchlightinstitute.org/research/integrated-benefits-our-vision-for-america-gov/">Integrated Benefits</a> blueprint (Oct. 30, 2026), every CivicDesk screen now compiles from open, tested YAML rules—not long prose guides.</p>
      </article>
      <article class="cd-card">
        <h2>How we help you reuse proof once without holding your data (Rungs 5 &amp; 6)</h2>
        <p class="cd-clock-note">In Searchlight's ladder of benefit delivery, Rung 5 means reusing one approved benefit letter to skip repeat income checks elsewhere, and Rung 6 means agencies matching records automatically without a new form. Instead of a central database, CivicDesk runs 100% as static files—giving you shortest-path legal bridges, printable cover slips to push back on extra paperwork, and local calendar reminders.</p>
      </article>
      <article class="cd-card">
        <h2>Privacy &amp; transparency</h2>
        <p class="cd-clock-note">Zero cookies, zero analytics, zero third-party scripts, and strict <code>no-referrer</code> headers. All code is MIT-licensed and all rules are CC BY 4.0 on <a href="${REPO_URL}">GitHub</a>.</p>
      </article>
    </div>
  `;

  return renderLayout({
    title: "Public Charter & Rebuild",
    description:
      "Transparent documentation of the CivicDesk clean-slate rebuild based on the Searchlight Institute framework.",
    safetySensitive: false,
    surface: "reference",
    routePath: "/about/",
    bodyHtml: body,
  });
}

export function renderNotFoundPage(): string {
  const body = `
    <h1>Page not found.</h1>
    <p class="cd-lead">CivicDesk rebuilt from scratch. Pick a topic from the start page.</p>
    <div class="cd-tools-row">
      <a class="cd-btn" href="/">${renderIcon("home", "cd-icon-sm")}<span>Go to start page</span></a>
    </div>
  `;

  return renderLayout({
    title: "Page Not Found",
    description: "Start from the CivicDesk front door.",
    safetySensitive: false,
    surface: "front-door",
    routePath: "/404.html",
    bodyHtml: body,
  });
}
