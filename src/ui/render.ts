import type {
  AuthorityLayer,
  ChannelId,
  ConceptMap,
  DecisionMode,
  EvaluationResult,
  FactEntry,
  LegalBridge,
  ProofToken,
  RuleWorkflow,
  TriageQuestion,
} from "../engine/types.js";
import {
  renderIcon,
  renderNoticeMatcherSvg,
  renderQrCodeSvg,
} from "./icons.js";

const REPO_URL = "https://github.com/radiofreelove/civicdesk";
const STEWARD_NAME = "Theia";
const STEWARD_EMAIL = "rocicorp@muse.ai";
const OREGON_LAW_HELP_DIR =
  "https://oregonlawhelp.org/Search-for-lawyers-legal-help";

export interface AssetPaths {
  cssHref: string;
  jsHref: string;
  buildStamp?: string;
}

const DEFAULT_ASSETS: AssetPaths = {
  cssHref: "/assets/site.css",
  jsHref: "/assets/app.js",
  buildStamp: "Nov 30, 2026",
};

export const PROOF_TOKEN_LABELS: Record<ProofToken, string> = {
  medicaid: "OHP / Medicaid",
  snap: "SNAP (food)",
  tanf: "TANF",
  ssi: "SSI",
  wic: "WIC",
  liheap: "LIHEAP (heat)",
  msp: "Medicare Savings (MSP)",
};

export const PROOF_DISPLAY_ORDER: readonly ProofToken[] = [
  "medicaid",
  "snap",
  "tanf",
  "ssi",
  "wic",
  "liheap",
  "msp",
] as const;

export function esc(str: string): string {
  return str
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;")
    .replace(/"/g, "&quot;")
    .replace(/'/g, "&#39;");
}

const SHORT_MONTHS = [
  "Jan",
  "Feb",
  "Mar",
  "Apr",
  "May",
  "Jun",
  "Jul",
  "Aug",
  "Sep",
  "Oct",
  "Nov",
  "Dec",
];

export function formatHumanDate(iso: string): string {
  const m = /^(\d{4})-(\d{2})-(\d{2})$/.exec(iso);
  if (!m) return iso;
  const year = Number(m[1]);
  const monthIdx = Number(m[2]) - 1;
  const day = Number(m[3]);
  const month = SHORT_MONTHS[monthIdx];
  if (!month) return iso;
  return `${month} ${day}, ${year}`;
}

export function formatMonthYear(iso: string): string {
  const m = /^(\d{4})-(\d{2})-(\d{2})$/.exec(iso);
  if (!m) return iso;
  const year = Number(m[1]);
  const monthIdx = Number(m[2]) - 1;
  const month = SHORT_MONTHS[monthIdx];
  if (!month) return iso;
  return `${month} ${year}`;
}

const AUTHORITY_META: Record<
  DecisionMode,
  { label: string; icon: string; css: string }
> = {
  rule_bound: {
    label: "Written rule",
    icon: "book",
    css: "cd-auth-rule_bound",
  },
  judgment_bound: {
    label: "Court/agency decides",
    icon: "badge",
    css: "cd-auth-judgment_bound",
  },
  in_court: {
    label: "Rule in court",
    icon: "gavel",
    css: "cd-auth-in_court",
  },
  local_varies: {
    label: "Local varies",
    icon: "compass",
    css: "cd-auth-local_varies",
  },
};

const AUTHORITY_LAYER_LABELS: Record<AuthorityLayer, string> = {
  statute: "Statute",
  regulation: "Agency regulation",
  guidance: "Agency guidance",
  state_option: "State choice",
  local_memo: "Local policy",
  court_order: "Court order",
  practice_observed: "Observed practice",
};

const CHANNEL_META: Record<ChannelId, { label: string; icon: string }> = {
  online: { label: "Online", icon: "globe" },
  phone_711: { label: "Phone/711", icon: "phone" },
  mail: { label: "Mail", icon: "mail" },
  in_person: { label: "In person", icon: "building" },
};

function sourceHostLabel(urlStr: string): string {
  try {
    const host = new URL(urlStr).hostname.toLowerCase();
    if (host.includes("oregonlegislature.gov")) return "Oregon Legislature";
    if (host.includes("sos.state.or.us")) return "Oregon Admin. Rules";
    if (host.includes("courts.oregon.gov")) return "Oregon Courts";
    if (host.includes("oregon.gov")) return "Oregon.gov";
    if (host.includes("ecfr.gov")) return "eCFR";
    if (host.includes("uscode.house.gov")) return "U.S. Code";
    if (host.includes("federalregister.gov")) return "Federal Register";
    if (host.includes("ssa.gov")) return "Social Security";
    if (host.includes("hud.gov")) return "HUD.gov";
    return host.replace(/^www\./, "");
  } catch {
    return "Official source";
  }
}

export function renderAuthorityPill(
  mode: DecisionMode,
  compact = false
): string {
  const m = AUTHORITY_META[mode];
  const sizeClass = compact ? " cd-auth-pill-sm" : "";
  return `<span class="cd-auth-pill ${m.css}${sizeClass}">${renderIcon(m.icon, "cd-icon-sm")}<span>${esc(m.label)}</span></span>`;
}

function renderPassHeaderAuthority(modes: DecisionMode[], primary: DecisionMode): string {
  if (modes.length <= 1) {
    return renderAuthorityPill(primary);
  }
  return `<span class="cd-auth-pill cd-auth-mixed">${renderIcon("scale", "cd-icon-sm")}<span>Varies by step</span></span>`;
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

function buildEmailMismatchUrl(params: {
  routePath: string;
  workflowId?: string;
  citation?: string;
}): string {
  const subject = params.workflowId
    ? `CivicDesk rule error: ${params.workflowId}`
    : `CivicDesk rule error: ${params.routePath}`;
  const bodyLines = [
    `Page: https://civicdesk.net${params.routePath}`,
    params.citation ? `Rule cited: ${params.citation}` : "",
    "",
    "Reminder: Never include your name, case number, address, or personal details. Verified rule fixes are logged publicly.",
    "",
    "What did the agency, landlord, or court ask for or say?",
  ].filter((l, i, arr) => l !== "" || (i > 0 && arr[i - 1] !== ""));
  return `mailto:${STEWARD_EMAIL}?subject=${encodeURIComponent(subject)}&body=${encodeURIComponent(bodyLines.join("\n"))}`;
}

type NavKey = "topics" | "bridges" | "open" | "about" | "none";

function navKeyForRoute(routePath: string): NavKey {
  if (routePath === "/" || routePath.startsWith("/or/")) return "topics";
  if (routePath.startsWith("/bridges/")) return "bridges";
  if (routePath.startsWith("/open/")) return "open";
  if (routePath.startsWith("/about/") || routePath.startsWith("/helpers/")) {
    return "about";
  }
  return "none";
}

interface LayoutOptions {
  title: string;
  description: string;
  safetySensitive: boolean;
  surface: "front-door" | "question" | "action-pass" | "reference";
  routePath: string;
  bodyHtml: string;
  assets?: AssetPaths;
}

export function renderLayout(opts: LayoutOptions): string {
  const assets = opts.assets ?? DEFAULT_ASSETS;
  const activeNav = navKeyForRoute(opts.routePath);
  const navItems: Array<{ key: NavKey; href: string; label: string }> = [
    { key: "topics", href: "/", label: "Topics" },
    { key: "bridges", href: "/bridges/", label: "Reuse one benefit letter" },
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
    ? `<a class="cd-skip" data-cd-exit="true" href="https://www.weather.gov" rel="nofollow noreferrer">Exit this page now</a>`
    : "";

  const exitBar = opts.safetySensitive
    ? `<aside class="cd-exit-bar" aria-label="Quick exit">
        <p class="cd-exit-hint">Need to leave fast? Press <strong>Shift</strong> three times or use this button.</p>
        <a class="cd-exit-btn" data-cd-exit="true" href="https://www.weather.gov" rel="nofollow noreferrer">${renderIcon("shield", "cd-icon-sm")}<span>Exit this page</span></a>
      </aside>`
    : "";

  const footerMismatchUrl = buildMismatchUrl({ routePath: opts.routePath });
  const footerEmailUrl = buildEmailMismatchUrl({ routePath: opts.routePath });
  const footerEmailLabel = opts.safetySensitive
    ? `Email rule error (${STEWARD_EMAIL} — no personal details)`
    : `Email rule error (${STEWARD_EMAIL})`;
  const footerMismatchLabel = opts.safetySensitive
    ? "Report on GitHub (public — no personal details)"
    : "Report on GitHub";
  const buildStampHtml = assets.buildStamp
    ? `<p class="cd-build-stamp">Build: ${esc(assets.buildStamp)}</p>`
    : "";

  return `<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <meta name="description" content="${esc(opts.description)}">
  <meta name="referrer" content="no-referrer">
  <title>${esc(opts.title)} — CivicDesk</title>
  <link rel="icon" href="/favicon.svg" type="image/svg+xml">
  <link rel="icon" href="/favicon.ico" sizes="32x32">
  <link rel="stylesheet" href="${esc(assets.cssHref)}">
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
      ${buildStampHtml}
      <div class="cd-footer-links">
        <a href="/helpers/">Helping someone?</a>
        <a href="/v1/index.json">JSON API</a>
        <a href="/llms.txt">AI rules (llms.txt)</a>
        <a href="${esc(footerEmailUrl)}">${esc(footerEmailLabel)}</a>
        <a href="${esc(footerMismatchUrl)}">${esc(footerMismatchLabel)}</a>
      </div>
    </footer>
  </div>
  <script src="${esc(assets.jsHref)}" defer></script>
</body>
</html>
`;
}

export function renderHomePage(
  workflows: RuleWorkflow[],
  assets?: AssetPaths
): string {
  const concrete = workflows
    .filter((w) => !w.abstract)
    .sort((a, b) => (a.home_order ?? 99) - (b.home_order ?? 99));

  // Compute checked month from the oldest source_retrieved across concrete workflows so we never overstate freshness
  const retrievedDates: string[] = [];
  for (const w of concrete) {
    for (const c of w.criteria) {
      if (c.source_retrieved) retrievedDates.push(c.source_retrieved);
    }
  }
  retrievedDates.sort();
  const checkedMonth =
    retrievedDates.length > 0
      ? formatMonthYear(retrievedDates[0])
      : "Nov 2026";

  const tiles = concrete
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
    <p class="cd-context-pill">${renderIcon("pin", "cd-icon-sm")}<span>Oregon &middot; Laws checked ${esc(checkedMonth)}</span></p>
    <h1>Get clear next steps.</h1>
    <p class="cd-lead">Pick a topic. Nothing saved.</p>
    <div class="cd-tile-grid">
      ${tiles}
      <a class="cd-tile cd-tile-wide" href="/bridges/">
        <span class="cd-tile-icon">${renderIcon("key")}</span>
        <span class="cd-tile-body">
          <span class="cd-tile-title">Reuse one benefit letter</span>
          <span class="cd-tile-cue">Skip repeat checks, fees</span>
        </span>
        <span class="cd-tile-arrow">${renderIcon("arrow_right", "cd-icon-sm")}</span>
      </a>
    </div>
    <div class="cd-helper-callout">
      <span>Helping someone?</span>
      <a href="/helpers/">${renderIcon("users", "cd-icon-sm")}<span>Helper guide, flyer</span></a>
    </div>
  `;

  return renderLayout({
    title: "Clear next steps for Oregon rules",
    description:
      "Oregon benefits, eviction notices, security deposits, and ID updates. See deadlines, required proof, and printable slips. Free. Nothing you enter is saved.",
    safetySensitive: false,
    surface: "front-door",
    routePath: "/",
    bodyHtml: body,
    assets,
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
  assets?: AssetPaths;
}): string {
  const {
    workflow,
    question,
    stepNumber,
    totalSteps,
    backHref,
    optionHrefs,
    routePath,
    assets,
  } = params;

  const backLabel = stepNumber === 1 ? "All Oregon topics" : "Back";
  const startOverLink =
    stepNumber > 1
      ? `<a class="cd-chip-reset" href="/${esc(workflow.slug)}/">Start over</a>`
      : "";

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

  const dotsHtml =
    totalSteps > 1
      ? `<span class="cd-step-dots" aria-hidden="true">${Array.from(
          { length: totalSteps },
          (_, i) =>
            `<span class="cd-step-dot${i < stepNumber ? " is-active" : ""}"></span>`
        ).join("")}</span>`
      : "";

  const stepBadgeHtml =
    totalSteps > 1
      ? `<span class="cd-step-badge">${dotsHtml}<span>Step ${stepNumber} of ${totalSteps}</span></span>`
      : `<span class="cd-step-badge">1 step</span>`;

  const body = `
    <div class="cd-step-meta">
      <div class="cd-step-actions">
        <a class="cd-back-link" href="${esc(backHref)}">${renderIcon("arrow_left", "cd-icon-sm")}<span>${backLabel}</span></a>
        ${startOverLink}
      </div>
      ${stepBadgeHtml}
    </div>
    <h1>${esc(question.prompt)}</h1>
    <div class="cd-tile-grid">
      ${cards}
    </div>
  `;

  return renderLayout({
    title: `${workflow.short_title} — Step ${stepNumber} of ${totalSteps}`,
    description: `${workflow.title}: ${workflow.summary_line} Free. Nothing you enter is saved.`,
    safetySensitive: workflow.safety_sensitive,
    surface: "question",
    routePath,
    bodyHtml: body,
    assets,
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
      ? `<nav class="cd-chip-row" aria-label="Your choices">
          <span class="cd-chip-label">Choices:</span>
          ${chips
            .map(
              (ch) =>
                `<a class="cd-answer-chip" href="${esc(ch.editHref)}">${renderIcon("check", "cd-icon-sm")}<span>${esc(ch.label)}</span></a>`
            )
            .join("")}
          <a class="cd-chip-reset cd-no-print" href="/${esc(workflow.slug)}/">Start over</a>
        </nav>`
      : "";

  const computableClocks = evaluation.clocks.filter(
    (clk) => clk.trigger !== "renewal_cycle"
  );
  const recurringSchedules = evaluation.clocks.filter(
    (clk) => clk.trigger === "renewal_cycle"
  );

  const hasNoticeClock = computableClocks.some(
    (clk) => clk.trigger === "notice_date"
  );
  const noticeHtml =
    workflow.notice_matcher && hasNoticeClock
      ? `<div class="cd-notice-box">
          ${renderNoticeMatcherSvg(workflow.notice_matcher.highlight_label)}
          <p class="cd-notice-text"><strong>${esc(workflow.notice_matcher.title)}:</strong> ${esc(workflow.notice_matcher.hint)}</p>
        </div>`
      : "";

  const multiClock = computableClocks.length > 1;
  const computableClocksHtml = computableClocks
    .map((clk, idx) => {
      const inputId = `cd-date-${passId}-${idx}`;
      const baseDateLabel =
        clk.trigger === "key_return"
          ? "Key return date"
          : clk.trigger === "effective_date"
            ? "Effective date"
            : "Notice date";
      const dateLabel = multiClock
        ? `${baseDateLabel} (${clk.days}d)`
        : baseDateLabel;
      const altSelect = clk.alternate_days
        ? `<select class="cd-inline-select" aria-label="Notice period" data-cd-days-select="${esc(inputId)}">
            <option value="${clk.days}">${clk.days}-day</option>
            <option value="${clk.alternate_days.days}">${esc(clk.alternate_days.label)}</option>
          </select>`
        : "";
      const mailToggle = clk.mail_extra_days
        ? `<label class="cd-inline-check"><input type="checkbox" data-cd-mail-extra-for="${esc(inputId)}" data-mail-days="${clk.mail_extra_days}"><span>Mailed (+${clk.mail_extra_days}d)</span></label>`
        : "";
      return `<div class="cd-clock-box">
        <p class="cd-section-label">${multiClock ? esc(clk.deadline_label) : "Key deadline"}</p>
        <ol class="cd-clock-track">
          <li class="cd-clock-node"><strong>Start</strong>${esc(clk.start_label)}</li>
          <li class="cd-clock-node"><strong>Deadline</strong>${esc(clk.deadline_label)}</li>
          <li class="cd-clock-node"><strong>After</strong>${esc(clk.after_label)}</li>
        </ol>
        <div class="cd-tools-row cd-no-print">
          <label class="cd-date-label" for="${esc(inputId)}">${esc(dateLabel)}</label>
          <input class="cd-date-input" id="${esc(inputId)}" type="date" data-cd-date-input="true" data-ics-days="${clk.days}" data-ics-unit="${clk.unit}">
          ${altSelect}
          ${mailToggle}
          <button class="cd-btn cd-btn-secondary cd-btn-compact" type="button" data-cd-use-today="${esc(inputId)}">Today</button>
          <button class="cd-btn cd-btn-secondary cd-btn-compact" type="button" data-cd-ics-btn="true" data-date-input="${esc(inputId)}" data-ics-slug="${esc(workflow.workflow_id)}" data-ics-title="${esc(clk.ics_title)}" data-ics-days="${clk.days}" data-ics-unit="${clk.unit}" data-ics-note="${esc(clk.consequence)}">${renderIcon("calendar", "cd-icon-sm")}<span>Save .ics</span></button>
        </div>
        <p class="cd-deadline-preview" data-cd-deadline-preview="${esc(inputId)}" aria-live="polite"></p>
      </div>`;
    })
    .join("");

  const scheduleNotesHtml = recurringSchedules
    .map(
      (clk) =>
        `<div class="cd-schedule-box"><p><strong>Schedule:</strong> ${esc(clk.consequence)}</p></div>`
    )
    .join("");

  const clocksHtml =
    computableClocks.length > 0 || recurringSchedules.length > 0
      ? `<div class="cd-clock-stack">${computableClocksHtml}${scheduleNotesHtml}</div>`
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
                ${renderAuthorityPill(c.decision_mode, true)}
                <span class="cd-tag cd-fee-tag">${esc(c.action_step.fee_label)}</span>
                ${channels}
                <a class="cd-official-link" href="${esc(c.action_step.official_url)}">${renderIcon("external", "cd-icon-sm")}<span>${esc(officialLabel)}</span></a>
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
          <p class="cd-section-label">Letter unlocks</p>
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

  const followUps = evaluation.matched_criteria.flatMap(
    (c) => c.action_step.also_update ?? []
  );
  const alsoUpdateDetails =
    followUps.length > 0
      ? `<details class="cd-details" data-cd-print-open="true">
          ${renderDetailsSummary("id_card", "Also update: passport &amp; birth record")}
          <div class="cd-details-body">
            <ul class="cd-proof-list">
              ${followUps
                .map(
                  (item) =>
                    `<li><strong>${esc(item.label)}:</strong> ${esc(item.detail)} <a href="${esc(item.url)}">Official instructions (${esc(sourceHostLabel(item.url))})</a></li>`
                )
                .join("")}
            </ul>
          </div>
        </details>`
      : "";

  const coverNotes = evaluation.matched_criteria
    .map((c) => c.action_step.cover_slip_note)
    .filter((n): n is string => Boolean(n));

  const coverSlipDetails =
    coverNotes.length > 0
      ? `<details class="cd-details" data-cd-cover-details="true" data-cd-print-open="true">
          ${renderDetailsSummary("document", "Printable legal cover slip")}
          <div class="cd-details-body">
            <div class="cd-cover-slip">
              <p class="cd-slip-heading"><strong>Attach this slip to your notice or form:</strong></p>
              <p>${esc(coverNotes.join(" "))}</p>
              <p class="cd-slip-blanks">Name: ________________________ &nbsp; Date: ______________ &nbsp; Case / ID #: __________________</p>
              <p>Laws checked ${esc(formatHumanDate(workflow.last_verified))} via CivicDesk (${esc(workflow.workflow_id)}).</p>
            </div>
            <div class="cd-tools-row cd-no-print">
              <button class="cd-btn" type="button" data-cd-print="true">${renderIcon("printer", "cd-icon-sm")}<span>Print this pass</span></button>
              <button class="cd-btn cd-btn-secondary" type="button" data-cd-copy-slip="true">${renderIcon("copy", "cd-icon-sm")}<span>Copy text</span></button>
              <span class="cd-copy-status" data-cd-copy-status="true" aria-live="polite"></span>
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
  const emailReportUrl = buildEmailMismatchUrl({
    routePath,
    workflowId: workflow.workflow_id,
    citation: primaryCite,
  });

  const clockDetailsHtml =
    evaluation.clocks.length > 0
      ? `<ul class="cd-proof-list">${evaluation.clocks
          .map(
            (clk) =>
              `<li><strong>${esc(clk.deadline_label)}:</strong> ${esc(clk.consequence)}</li>`
          )
          .join("")}</ul>`
      : "";

  const potentialBridgesHtml =
    evaluation.potential_bridges.length > 0
      ? `<p><strong>If you get a benefit letter later:</strong> ${evaluation.potential_bridges
          .map(
            (b) =>
              `<a href="/bridges/#${esc(b.bridge_id)}">${esc(b.to_label)}</a>`
          )
          .join(", ")}.</p>`
      : "";

  const proofDrawer = `<details class="cd-details" data-cd-print-open="true">
    ${renderDetailsSummary("scale", "Law, dates &amp; official links")}
    <div class="cd-details-body">
      <p>Effective from ${esc(formatHumanDate(workflow.effective_from))}. Laws checked ${esc(formatHumanDate(workflow.last_verified))}.</p>
      ${clockDetailsHtml}
      <ul class="cd-proof-list">
        ${evaluation.matched_criteria
          .map((c) => {
            const layerLabel = AUTHORITY_LAYER_LABELS[c.authority_layer];
            const disc = c.discretion
              ? ` Discretion: ${esc(c.discretion.authority_holder)} (${esc(c.discretion.bounds)})`
              : "";
            const over = c.verification.common_oververification
              ? ` Proof protection: ${esc(c.verification.common_oververification)}`
              : "";
            const guard = c.verification.rule_guardrail
              ? ` Key rule: ${esc(c.verification.rule_guardrail)}`
              : "";
            const srcLabel = `${c.cite} (${sourceHostLabel(c.source_url)})`;
            return `<li><strong>${esc(c.cite)}</strong> (${esc(layerLabel)}, checked ${esc(formatHumanDate(c.source_retrieved))}): ${esc(c.verification.legally_sufficient)}${disc}${over}${guard} <a href="${esc(c.source_url)}">${esc(srcLabel)}</a></li>`;
          })
          .join("")}
      </ul>
      ${potentialBridgesHtml}
      <p><strong>Talk to a person in Oregon:</strong> Call <a href="tel:211">211</a> or <a href="tel:18666986155">1&#8209;866&#8209;698&#8209;6155</a> (TTY: dial 711), text your ZIP code to 898211 (English &amp; Spanish), or search <a href="${OREGON_LAW_HELP_DIR}">Oregon Law Help</a> for free legal aid.</p>
      ${
        coverNotes.length === 0
          ? `<div class="cd-tools-row cd-no-print"><button class="cd-btn cd-btn-secondary" type="button" data-cd-print="true">${renderIcon("printer", "cd-icon-sm")}<span>Print this pass</span></button></div>`
          : ""
      }
      <p class="cd-no-print">Agency disagreed or asked for extra paper? <a href="${esc(emailReportUrl)}">Email ${STEWARD_NAME} (${STEWARD_EMAIL})</a> or <a href="${esc(mismatchUrl)}">report on GitHub</a>. Never include personal or case details — verified fixes are logged publicly.</p>
    </div>
  </details>`;

  const humanHelpHtml =
    workflow.domain === "courts_and_records"
      ? `Need legal help? <a href="${OREGON_LAW_HELP_DIR}">Oregon Law Help</a> &middot; Call <a href="tel:211">211</a> (interpreters)`
      : workflow.safety_sensitive
        ? `Need legal help? <a href="${OREGON_LAW_HELP_DIR}">Oregon Law Help</a> &middot; Call <a href="tel:211">211</a>`
        : `Need a person? Call <a href="tel:211">211</a> (interpreters) &middot; <a href="${OREGON_LAW_HELP_DIR}">Oregon Law Help</a>`;

  const passFooterHtml = `<div class="cd-pass-footer">
    <p class="cd-pass-help">${humanHelpHtml}</p>
    <p class="cd-pass-disclaimer">Checked ${esc(formatHumanDate(workflow.last_verified))} &middot; Not government or legal advice.</p>
  </div>`;

  const displayHeading =
    !standalone && sectionLabel ? sectionLabel : workflow.short_title;
  const headingMarkup = `<${headingTag}>${esc(displayHeading)}</${headingTag}>`;
  const ariaSection = sectionLabel ?? `${workflow.short_title} action pass`;

  return `${backBarHtml}${standalone ? chipsHtml : ""}
    <section class="cd-pass" aria-label="${esc(ariaSection)}">
      <div class="cd-pass-head">
        ${headingMarkup}
        ${renderPassHeaderAuthority(evaluation.decision_modes, evaluation.primary_decision_mode)}
      </div>
      ${noticeHtml}
      ${clocksHtml}
      ${proofHtml}
      ${shieldHtml}
      ${stepsHtml}
      ${unlocksHtml}
      ${alsoUpdateDetails}
      ${coverSlipDetails}
      ${proofDrawer}
      ${passFooterHtml}
    </section>`;
}

export function renderActionPassPage(params: {
  workflow: RuleWorkflow;
  evaluation: EvaluationResult;
  chips: AnswerChip[];
  passId: string;
  routePath: string;
  showBackToTopics?: boolean;
  assets?: AssetPaths;
}): string {
  const chipSummary =
    params.chips.length > 0
      ? ` (${params.chips.map((c) => c.label).join(", ")})`
      : "";
  const description = `${params.workflow.title}${chipSummary}: see your deadlines, required proof, and printable cover slip. Free. Nothing you enter is saved.`;

  return renderLayout({
    title: `${params.workflow.short_title} — Your Action Pass`,
    description,
    safetySensitive: params.workflow.safety_sensitive,
    surface: "action-pass",
    routePath: params.routePath,
    assets: params.assets,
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
  assets?: AssetPaths;
}): string {
  const { workflow, passes, routePath, assets } = params;

  const supportHtml = workflow.support_line
    ? `<div class="cd-support-bar">
        <strong>${esc(workflow.support_line.label)}:</strong>
        <a class="cd-support-link" href="${esc(workflow.support_line.phone_href)}">${renderIcon("phone", "cd-icon-sm")}<span>${esc(workflow.support_line.phone_display).replace(/-/g, "&#8209;")}</span></a>
        ${workflow.support_line.text_note ? `<span>${esc(workflow.support_line.text_note)}</span>` : ""}
      </div>`
    : "";

  const description = `${workflow.title}: ${workflow.summary_line} Free. Nothing you enter is saved.`;

  if (passes.length === 1) {
    return renderLayout({
      title: workflow.short_title,
      description,
      safetySensitive: true,
      surface: "action-pass",
      routePath,
      assets,
      bodyHtml:
        supportHtml +
        renderActionPassBlock({
          workflow,
          evaluation: passes[0].evaluation,
          chips: [],
          headingTag: "h1",
          passId: passes[0].passId,
          standalone: true,
          routePath,
          showBackToTopics: true,
        }),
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
    <p class="cd-lead"><strong>Privacy note:</strong> Options stay on this one page so what you tap never enters your browser history.</p>
    ${supportHtml}
    <div class="cd-card-stack cd-branch-group" data-cd-branch-group="true">
      ${blocks}
    </div>
  `;

  return renderLayout({
    title: workflow.short_title,
    description,
    safetySensitive: true,
    surface: "reference",
    routePath,
    bodyHtml: body,
    assets,
  });
}

export function renderBridgesPage(params: {
  allBridges: LegalBridge[];
  displayedBridges: LegalBridge[];
  activeProof: ProofToken | null;
  availableProofs: ProofToken[];
  routePath: string;
  assets?: AssetPaths;
}): string {
  const {
    allBridges,
    displayedBridges,
    activeProof,
    availableProofs,
    routePath,
    assets,
  } = params;

  const filterLinks = [
    `<a class="cd-filter-pill" href="/bridges/"${activeProof === null ? ' aria-current="page"' : ""}>All letters (${allBridges.length})</a>`,
    ...availableProofs.map((tok) => {
      const label = PROOF_TOKEN_LABELS[tok];
      const href = `/bridges/${tok}/`;
      const isCurrent = activeProof === tok;
      return `<a class="cd-filter-pill" href="${esc(href)}"${isCurrent ? ' aria-current="page"' : ""}>${esc(label)}</a>`;
    }),
  ].join("\n        ");

  const statusText =
    activeProof === null
      ? `Showing all ${displayedBridges.length} legal bridges.`
      : `${PROOF_TOKEN_LABELS[activeProof]} unlocks ${displayedBridges.length} of ${allBridges.length} legal bridges.`;

  const resetLink =
    activeProof !== null
      ? `<a class="cd-btn cd-btn-secondary cd-btn-compact cd-no-print" href="/bridges/">Clear selection</a>`
      : "";

  const cards = displayedBridges
    .map((b) => {
      const skipType =
        b.rung === 6 ? "Automatic agency match" : "Counts as proof";
      const srcLabel = `${b.cite} (${sourceHostLabel(b.source_url)})`;
      return `<article class="cd-card" id="${esc(b.bridge_id)}">
        <div class="cd-pass-head">
          <h2>${esc(b.to_label)}</h2>
          ${renderAuthorityPill(b.decision_mode)}
        </div>
        <p class="cd-clock-note"><strong>${skipType}:</strong> ${esc(b.from_label)} &rarr; ${esc(b.friction_bypassed)}</p>
        <p class="cd-clock-note"><strong>Also requires:</strong> ${esc(b.also_requires)}</p>
        ${
          b.oververification_warning
            ? `<div class="cd-shield-box"><strong>Proof check:</strong> ${esc(b.oververification_warning)}</div>`
            : ""
        }
        <div class="cd-meta-row">
          <a class="cd-official-link" href="${esc(b.official_url)}">${renderIcon("external", "cd-icon-sm")}<span>${esc(b.official_label)}</span></a>
        </div>
        <details class="cd-details" data-cd-cover-details="true" data-cd-print-open="true">
          ${renderDetailsSummary("document", "Printable legal cover slip &amp; source")}
          <div class="cd-details-body">
            <div class="cd-cover-slip">
              <p>${esc(b.cover_slip_text)}</p>
              <p class="cd-slip-blanks">Name: ________________________ &nbsp; Date: ______________ &nbsp; Case / ID #: __________________</p>
              <p><strong>Law:</strong> <a href="${esc(b.source_url)}">${esc(srcLabel)}</a> (checked ${esc(formatHumanDate(b.last_verified))})</p>
            </div>
            ${
              b.discretion
                ? `<p><strong>Decision maker:</strong> ${esc(b.discretion.authority_holder)} — ${esc(b.discretion.bounds)}</p>`
                : ""
            }
            ${b.status_note ? `<p><strong>Note:</strong> ${esc(b.status_note)}</p>` : ""}
            <div class="cd-tools-row cd-no-print">
              <button class="cd-btn cd-btn-secondary" type="button" data-cd-print="true">${renderIcon("printer", "cd-icon-sm")}<span>Print slip</span></button>
              <button class="cd-btn cd-btn-secondary" type="button" data-cd-copy-slip="true">${renderIcon("copy", "cd-icon-sm")}<span>Copy text</span></button>
              <span class="cd-copy-status" data-cd-copy-status="true" aria-live="polite"></span>
            </div>
          </div>
        </details>
      </article>`;
    })
    .join("\n");

  const activeTitle =
    activeProof === null
      ? "Reuse One Benefit Letter — Automatic Proof Skips"
      : `${PROOF_TOKEN_LABELS[activeProof]} — Reuse One Benefit Letter`;

  const description =
    activeProof === null
      ? "Already have an OHP, SNAP, TANF, SSI, WIC, or LIHEAP letter? See which repeat income checks and court fees it can help skip in Oregon. Free. Nothing saved."
      : `See which ${displayedBridges.length} Oregon programs and court fee waivers accept your ${PROOF_TOKEN_LABELS[activeProof]} letter. Printable slips included. Free. Nothing saved.`;

  const body = `
    <h1>Reuse one benefit letter.</h1>
    <p class="cd-lead">Choose a benefit letter you already hold to see which repeat income checks and fees it can help skip.</p>
    <nav class="cd-filter-nav cd-no-print" aria-label="Filter by benefit letter">
      <p class="cd-filter-title">Letters you already hold</p>
      <div class="cd-check-grid">
        ${filterLinks}
      </div>
    </nav>
    <div class="cd-status-row">
      <p id="cd-bridge-status" class="cd-section-label">${esc(statusText)}</p>
      ${resetLink}
    </div>
    <div class="cd-card-stack">
      ${cards}
    </div>
  `;

  return renderLayout({
    title: activeTitle,
    description,
    safetySensitive: false,
    surface: "reference",
    routePath,
    bodyHtml: body,
    assets,
  });
}

export function renderOpenRulesPage(params: {
  facts: FactEntry[];
  concepts: ConceptMap[];
  workflowCount: number;
  caseCount: number;
  assets?: AssetPaths;
}): string {
  const { facts, concepts, workflowCount, caseCount, assets } = params;

  const conceptBlocks = concepts
    .map(
      (c) => `<article class="cd-card" id="concept-${esc(c.concept_id)}">
        <h2>${esc(c.label)} across programs</h2>
        <p class="cd-clock-note">${esc(c.summary)}</p>
        <ul class="cd-compare-list">
          ${c.programs
            .map(
              (p) => `<li class="cd-compare-item">
                <h3>${esc(p.program_name)}</h3>
                <p class="cd-clock-note">${esc(p.definition)}</p>
                <p class="cd-clock-note"><strong>Window:</strong> ${esc(p.window)} &middot; <a href="${esc(p.source_url)}">${esc(p.cite)} (${esc(sourceHostLabel(p.source_url))})</a></p>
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
        <p class="cd-clock-note"><strong>Source:</strong> <a href="${esc(f.authoritative_source.url)}">${esc(f.authoritative_source.agency)} (${esc(f.authoritative_source.system)})</a> &middot; <strong>Type:</strong> ${esc(f.volatility.replace(/_/g, " "))}</p>
      </li>`
    )
    .join("\n");

  const conceptTocItems = concepts
    .map(
      (c) =>
        `<li><a href="#concept-${esc(c.concept_id)}">${esc(c.label)} map</a></li>`
    )
    .join("\n        ");

  const body = `
    <h1>Open rules, tests &amp; reconciliation</h1>
    <p class="cd-lead">${workflowCount} compiled workflows verified by ${caseCount} automated conformance scenarios. Free for agencies, legal aid, and AI assistants.</p>
    <nav class="cd-toc cd-no-print" aria-label="On this page">
      <p class="cd-toc-title">On this page</p>
      <ul class="cd-toc-list">
        <li><a href="#api">JSON API &amp; schemas</a></li>
        ${conceptTocItems}
        <li><a href="#facts">Fact catalog</a></li>
        <li><a href="#guarantees">Technical guarantees</a></li>
      </ul>
    </nav>
    <div id="api" class="cd-tile-grid cd-toc-target">
      <a class="cd-tile" href="/v1/index.json">
        <span class="cd-tile-icon">${renderIcon("document")}</span>
        <span class="cd-tile-body">
          <span class="cd-tile-title">JSON API index</span>
          <span class="cd-tile-cue">/v1/index.json, /v1/inputs.json &amp; schemas</span>
        </span>
        <span class="cd-tile-arrow">${renderIcon("arrow_right", "cd-icon-sm")}</span>
      </a>
      <a class="cd-tile" href="/llms.txt">
        <span class="cd-tile-icon">${renderIcon("spark")}</span>
        <span class="cd-tile-body">
          <span class="cd-tile-title">AI rules guide</span>
          <span class="cd-tile-cue">/llms.txt machine instructions</span>
        </span>
        <span class="cd-tile-arrow">${renderIcon("arrow_right", "cd-icon-sm")}</span>
      </a>
    </div>
    <section class="cd-card-stack" aria-label="Cross-program reconciliation maps">
      ${conceptBlocks}
    </section>
    <section id="facts" class="cd-card cd-toc-target" aria-label="Zero-PII authoritative fact catalog">
      <h2>Authoritative fact catalog (zero PII)</h2>
      <ul class="cd-compare-list">
        ${factBlocks}
      </ul>
    </section>
    <section id="guarantees" class="cd-card cd-toc-target" aria-label="Technical security and caching guarantees">
      <h2>Technical security &amp; caching guarantees</h2>
      <p class="cd-clock-note">Compiled 100% as static files on Cloudflare Workers Static Assets with content-hashed CSS/JS, atomic deploys, strict <code>Content-Security-Policy: default-src 'self'</code>, <code>Referrer-Policy: no-referrer</code>, and <code>Cache-Control: no-store</code> on safety-sensitive routes.</p>
    </section>
  `;

  return renderLayout({
    title: "Open Rules, Reconciliation & Conformance API",
    description:
      "Open machine-readable Oregon civic rules, JSON Schemas, cross-program reconciliation maps, zero-PII fact catalog, and automated conformance tests.",
    safetySensitive: false,
    surface: "reference",
    routePath: "/open/",
    bodyHtml: body,
    assets,
  });
}

export function renderAboutPage(assets?: AssetPaths): string {
  const emailUrl = buildEmailMismatchUrl({ routePath: "/about/" });
  const body = `
    <h1>About CivicDesk</h1>
    <p class="cd-lead">CivicDesk shows the next step and the proof you need, with the law behind it. It is an independent public-interest project — not a government agency or legal advice.</p>
    <div class="cd-card-stack">
      <article class="cd-card">
        <h2>How we help you reuse one benefit letter</h2>
        <p class="cd-clock-note">Many laws let one approved benefit letter skip repeat income paperwork elsewhere, or require an agency to check its own records before asking you for pay stubs. Instead of storing personal data in a central database, CivicDesk runs 100% as static pages—giving you clear steps, printable legal cover slips, and local calendar reminders.</p>
      </article>
      <article class="cd-card">
        <h2>Open, tested public rules</h2>
        <p class="cd-clock-note">Built on Marina Nitze and Amira Boland's <a href="https://www.searchlightinstitute.org/research/integrated-benefits-our-vision-for-america-gov/">Searchlight Institute blueprint</a>, every screen compiles from open YAML rules verified by automated scenario tests rather than prose guides that drift out of date.</p>
      </article>
      <article class="cd-card">
        <h2>Privacy &amp; transparency</h2>
        <p class="cd-clock-note">We save nothing you enter: zero cookies, zero analytics, zero third-party scripts, and outgoing links never tell other sites you came from here. Code is MIT-licensed and rules are CC BY 4.0 on <a href="${REPO_URL}">GitHub</a>.</p>
      </article>
      <article class="cd-card">
        <h2>Steward &amp; rule corrections</h2>
        <p class="cd-clock-note">CivicDesk is maintained by <strong>${STEWARD_NAME}</strong> (<a href="${esc(emailUrl)}">${STEWARD_EMAIL}</a>). Spot an outdated deadline, fee, or agency mismatch? Email <a href="${esc(emailUrl)}">${STEWARD_EMAIL}</a> or open an issue on <a href="${REPO_URL}/issues">GitHub</a> — never include personal, medical, or case details. Every verified error is checked against primary <code>.gov</code> or court sources, logged publicly, and added as an automated test so it stays fixed.</p>
        <p class="cd-clock-note">Helping residents as a 211 navigator, librarian, legal aid worker, or community partner? See the <a href="/helpers/">Helper guide &amp; printable flyer</a>.</p>
      </article>
    </div>
  `;

  return renderLayout({
    title: "About CivicDesk",
    description:
      "About CivicDesk: an independent Oregon public-interest rules guide maintained by Theia with zero tracking, open citations, and tested accuracy.",
    safetySensitive: false,
    surface: "reference",
    routePath: "/about/",
    bodyHtml: body,
    assets,
  });
}

export function renderHelpersPage(assets?: AssetPaths): string {
  const emailUrl = buildEmailMismatchUrl({ routePath: "/helpers/" });
  const body = `
    <div class="cd-step-meta cd-no-print">
      <a class="cd-back-link" href="/">${renderIcon("arrow_left", "cd-icon-sm")}<span>All Oregon topics</span></a>
    </div>
    <h1>Helping someone use CivicDesk</h1>
    <p class="cd-lead">A quick guide for 211 navigators, librarians, legal aid intake staff, community health workers, and family members.</p>
    <div class="cd-tools-row cd-no-print">
      <a class="cd-btn" href="/helpers/flyer/">${renderIcon("printer", "cd-icon-sm")}<span>Open printable 1-page flyer</span></a>
    </div>
    <div class="cd-card-stack">
      <article class="cd-card">
        <h2>What to tell the person you are helping</h2>
        <p class="cd-clock-note">CivicDesk is free, independent, and not a government agency or legal advice. Nothing typed or tapped is ever saved — there are no accounts, no cookies, and no tracking. Every pass cites the primary law and the date it was checked.</p>
      </article>
      <article class="cd-card">
        <h2>How to walk through a pass together</h2>
        <ul class="cd-proof-list">
          <li><strong>Fix a wrong tap anytime:</strong> Tap any chip in <em>Your choices</em> at the top of a pass to jump straight back to that step.</li>
          <li><strong>Print or copy the cover slip:</strong> Open <em>Printable legal cover slip</em> to print a clerk-facing citation sheet or tap <em>Copy text</em> to paste into an online portal message or email.</li>
          <li><strong>Save a local deadline alarm:</strong> Enter the notice date and tap <em>Save .ics</em> to download a reminder file directly to the device — nothing is sent to a server.</li>
          <li><strong>Verify the exact law:</strong> Open <em>Law, dates &amp; official links</em> to see every statute, regulation, discretion boundary, and proof protection.</li>
        </ul>
      </article>
      <article class="cd-card">
        <h2>Shared-computer &amp; history privacy note</h2>
        <p class="cd-clock-note"><strong>Important for sharing links:</strong> On <a href="/or/lease-options/">Lease Options</a> and <a href="/or/id-records/">Name &amp; ID Records</a>, choices intentionally stay on one neutral URL so specific tabs never enter browser history. When sending either page to a resident, let them know which option tab to tap once it opens. Both routes also include a sticky <em>Exit this page</em> button and triple-<strong>Shift</strong> quick exit.</p>
      </article>
      <article class="cd-card">
        <h2>Report a real-world agency mismatch</h2>
        <p class="cd-clock-note">If a local office, landlord, or court asks for extra paperwork not required by law — or if a rule changes — email <strong>${STEWARD_NAME}</strong> at <a href="${esc(emailUrl)}">${STEWARD_EMAIL}</a> (no GitHub account needed) or file on <a href="${REPO_URL}/issues">GitHub</a>. Never send personal or case details; verified updates are logged publicly with new automated tests.</p>
      </article>
    </div>
  `;

  return renderLayout({
    title: "Helping Someone Use CivicDesk",
    description:
      "Guide and printable 1-page QR flyer for 211 navigators, librarians, legal aid intake staff, and helpers sharing CivicDesk in Oregon.",
    safetySensitive: false,
    surface: "reference",
    routePath: "/helpers/",
    bodyHtml: body,
    assets,
  });
}

export function renderFlyerPage(
  workflows: RuleWorkflow[],
  assets?: AssetPaths
): string {
  const concrete = workflows
    .filter((w) => !w.abstract)
    .sort((a, b) => (a.home_order ?? 99) - (b.home_order ?? 99));

  const qrSvg = renderQrCodeSvg(
    "https://civicdesk.net",
    "QR code linking to https://civicdesk.net"
  );

  const items = concrete
    .map(
      (w) => `<li class="cd-flyer-item">
        <h2>${esc(w.short_title)}</h2>
        <p>${esc(w.summary_line)}</p>
      </li>`
    )
    .join("\n");

  const body = `
    <div class="cd-step-meta cd-no-print">
      <a class="cd-back-link" href="/helpers/">${renderIcon("arrow_left", "cd-icon-sm")}<span>Helper guide</span></a>
      <button class="cd-btn" type="button" data-cd-print="true">${renderIcon("printer", "cd-icon-sm")}<span>Print this flyer</span></button>
    </div>
    <article class="cd-flyer" aria-label="Printable CivicDesk one-page flyer">
      <div class="cd-flyer-head">
        <div class="cd-flyer-title-wrap">
          <h1>CivicDesk — Clear next steps for Oregon rules</h1>
          <p class="cd-clock-note">Deadlines, required proof, and printable cover slips — backed by open law. Free. No account. Nothing you enter is saved.</p>
          <p class="cd-flyer-url">civicdesk.net</p>
        </div>
        <div class="cd-qr-box">
          ${qrSvg}
          <p class="cd-qr-caption">Scan for civicdesk.net</p>
        </div>
      </div>
      <ul class="cd-flyer-grid">
        ${items}
        <li class="cd-flyer-item">
          <h2>Reuse one benefit letter</h2>
          <p>Use an active OHP, SNAP, TANF, SSI, or LIHEAP letter to skip repeat income checks or ask to waive court fees.</p>
        </li>
      </ul>
      <div class="cd-pass-footer">
        <p class="cd-pass-help"><strong>Need to talk to a person?</strong> Call <strong>211</strong> or <strong>1&#8209;866&#8209;698&#8209;6155</strong> (TTY 711), or text your ZIP code to <strong>898211</strong> — free, confidential, language interpreters available. Free Oregon legal aid directory: <strong>oregonlawhelp.org</strong>.</p>
        <p class="cd-pass-disclaimer">CivicDesk is an independent public-interest project maintained by ${STEWARD_NAME} (${STEWARD_EMAIL}). It is not a government agency and does not provide legal advice.</p>
      </div>
    </article>
  `;

  return renderLayout({
    title: "Printable One-Page Flyer",
    description:
      "Print a one-page Oregon CivicDesk flyer with a scannable QR code for clinics, libraries, community centers, and court self-help desks.",
    safetySensitive: false,
    surface: "reference",
    routePath: "/helpers/flyer/",
    bodyHtml: body,
    assets,
  });
}

export function renderNotFoundPage(
  workflows: RuleWorkflow[],
  assets?: AssetPaths
): string {
  const concrete = workflows
    .filter((w) => !w.abstract)
    .sort((a, b) => (a.home_order ?? 99) - (b.home_order ?? 99));

  const tiles = concrete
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
    <h1>Page not found.</h1>
    <p class="cd-lead">That link may have been shortened or moved. Pick an Oregon topic below to get where you need to go.</p>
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
    <div class="cd-tools-row">
      <a class="cd-btn cd-btn-secondary" href="/">${renderIcon("home", "cd-icon-sm")}<span>Go to home page</span></a>
    </div>
  `;

  return renderLayout({
    title: "Page Not Found",
    description:
      "Page not found. Choose an Oregon topic on CivicDesk for benefits, renters' rights, ID records, lease options, or benefit-letter proof skips.",
    safetySensitive: false,
    surface: "reference",
    routePath: "/404.html",
    bodyHtml: body,
    assets,
  });
}
