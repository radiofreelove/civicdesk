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
import { renderIcon, renderNoticeMatcherSvg } from "./icons.js";

const REPO_URL = "https://github.com/radiofreelove/civicdesk";

export interface AssetPaths {
  cssHref: string;
  jsHref: string;
}

const DEFAULT_ASSETS: AssetPaths = {
  cssHref: "/assets/site.css",
  jsHref: "/assets/app.js",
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
  return `<span class="cd-auth-pill cd-auth-mixed">${renderIcon("scale", "cd-icon-sm")}<span>See step rules</span></span>`;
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
  const footerMismatchLabel = opts.safetySensitive
    ? "Report rule error (public GitHub — do not add personal details)"
    : "Report mismatch (opens GitHub)";

  return `<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <meta name="description" content="${esc(opts.description)}">
  <meta name="referrer" content="no-referrer">
  <title>${esc(opts.title)} — CivicDesk</title>
  <link rel="icon" href="/favicon.svg" type="image/svg+xml">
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
      <div class="cd-footer-links">
        <a href="/v1/index.json">JSON API</a>
        <a href="/llms.txt">AI rules (llms.txt)</a>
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
    <p class="cd-lead">Pick a topic. We save nothing you enter.</p>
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
      "Plain-language visual guides to Oregon benefits, renters' rights, and ID records backed by open machine-readable law.",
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

  const stepBadgeHtml =
    totalSteps > 1
      ? `<span class="cd-step-badge">Question ${stepNumber} of ${totalSteps}</span>`
      : `<span class="cd-step-badge">1 question</span>`;

  const body = `
    <div class="cd-step-meta">
      <a class="cd-back-link" href="${esc(backHref)}">${renderIcon("arrow_left", "cd-icon-sm")}<span>${backLabel}</span></a>
      ${stepBadgeHtml}
    </div>
    <h1>${esc(question.prompt)}</h1>
    <div class="cd-tile-grid">
      ${cards}
    </div>
  `;

  return renderLayout({
    title: `${workflow.short_title} — Question ${stepNumber}`,
    description: question.prompt,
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
          ${chips
            .map(
              (ch) =>
                `<a class="cd-answer-chip" href="${esc(ch.editHref)}">${renderIcon("check", "cd-icon-sm")}<span>${esc(ch.label)}</span></a>`
            )
            .join("")}
        </nav>`
      : "";

  const hasNoticeClock = evaluation.clocks.some(
    (clk) => clk.trigger === "notice_date"
  );
  const noticeHtml =
    workflow.notice_matcher && hasNoticeClock
      ? `<div class="cd-notice-box">
          ${renderNoticeMatcherSvg(workflow.notice_matcher.highlight_label)}
          <p class="cd-notice-text"><strong>${esc(workflow.notice_matcher.title)}:</strong> ${esc(workflow.notice_matcher.hint)}</p>
        </div>`
      : "";

  const multiClock = evaluation.clocks.length > 1;
  const clocksHtml =
    evaluation.clocks.length > 0
      ? `<div class="cd-clock-stack">${evaluation.clocks
          .map((clk, idx) => {
            const inputId = `cd-date-${passId}-${idx}`;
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
              <p class="cd-section-label">${multiClock ? `Deadline ${idx + 1}` : "Key deadline"}</p>
              <ol class="cd-clock-track">
                <li class="cd-clock-node"><strong>1. Start</strong>${esc(clk.start_label)}</li>
                <li class="cd-clock-node"><strong>2. Deadline</strong>${esc(clk.deadline_label)}</li>
                <li class="cd-clock-node"><strong>3. After</strong>${esc(clk.after_label)}</li>
              </ol>
              <div class="cd-tools-row cd-no-print">
                <label class="cd-date-label" for="${esc(inputId)}">Start date</label>
                <input class="cd-date-input" id="${esc(inputId)}" type="date" data-cd-date-input="true" data-ics-days="${clk.days}" data-ics-unit="${clk.unit}">
                ${altSelect}
                ${mailToggle}
                <button class="cd-btn cd-btn-secondary cd-btn-compact" type="button" data-cd-use-today="${esc(inputId)}">Today</button>
                <button class="cd-btn cd-btn-secondary cd-btn-compact" type="button" data-cd-ics-btn="true" data-date-input="${esc(inputId)}" data-ics-slug="${esc(workflow.workflow_id)}" data-ics-title="${esc(clk.ics_title)}" data-ics-days="${clk.days}" data-ics-unit="${clk.unit}" data-ics-note="${esc(clk.consequence)}">${renderIcon("calendar", "cd-icon-sm")}<span>Save .ics</span></button>
              </div>
              <p class="cd-deadline-preview" data-cd-deadline-preview="${esc(inputId)}" aria-live="polite"></p>
            </div>`;
          })
          .join("")}</div>`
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
              <p><strong>Attach this slip to your notice or form:</strong></p>
              ${coverNotes.map((n) => `<p>${esc(n)}</p>`).join("")}
              <p class="cd-slip-blanks">Name: ________________________ &nbsp; Date: ______________ &nbsp; Case / ID #: __________________</p>
              <p>Laws checked ${esc(formatHumanDate(workflow.last_verified))} via CivicDesk (${esc(workflow.workflow_id)}).</p>
            </div>
            <div class="cd-tools-row cd-no-print">
              <button class="cd-btn" type="button" data-cd-print="true">${renderIcon("printer", "cd-icon-sm")}<span>Print this pass</span></button>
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
  const drawerMismatchText = workflow.safety_sensitive
    ? "Agency disagreed? Report a rule error (public GitHub — never include personal details)"
    : "Agency disagreed or asked for extra paper? Report a rule mismatch (opens GitHub)";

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
      ${
        coverNotes.length === 0
          ? `<div class="cd-tools-row cd-no-print"><button class="cd-btn cd-btn-secondary" type="button" data-cd-print="true">${renderIcon("printer", "cd-icon-sm")}<span>Print this pass</span></button></div>`
          : ""
      }
      <p class="cd-no-print"><a href="${esc(mismatchUrl)}">${esc(drawerMismatchText)}</a></p>
    </div>
  </details>`;

  const headingMarkup = `<${headingTag}>${esc(workflow.short_title)}</${headingTag}>`;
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
  return renderLayout({
    title: `${params.workflow.short_title} — Your Action Pass`,
    description: params.workflow.summary_line,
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

  if (passes.length === 1) {
    return renderLayout({
      title: workflow.short_title,
      description: workflow.summary_line,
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
    description: workflow.summary_line,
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
      : `${PROOF_TOKEN_LABELS[activeProof]} unlocks ${displayedBridges.length} legal bridge${displayedBridges.length === 1 ? "." : "s."}`;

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
    description:
      "Pre-computed legal proof bridges across Oregon Health Plan, SNAP, WIC, HUD housing, school meals, Medicare Extra Help, weatherization, and Oregon courts.",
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
      (c) => `<article class="cd-card">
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

  const body = `
    <h1>Open rules, tests &amp; reconciliation</h1>
    <p class="cd-lead">${workflowCount} compiled workflows verified by ${caseCount} automated conformance scenarios. Free for agencies, legal aid, and AI assistants.</p>
    <div class="cd-tile-grid">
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
      "Searchlight Pillars 1-4 compiled into open static JSON: layered rules, zero-PII fact catalog, reconciliation maps, input vocabulary, and executable conformance suites.",
    safetySensitive: false,
    surface: "reference",
    routePath: "/open/",
    bodyHtml: body,
    assets,
  });
}

export function renderAboutPage(assets?: AssetPaths): string {
  const body = `
    <h1>About CivicDesk</h1>
    <p class="cd-lead">CivicDesk shows the next step and the proof you need, with the law behind it.</p>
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
        <p class="cd-clock-note">We save nothing you enter: zero cookies, zero analytics, zero third-party scripts, and strict <code>no-referrer</code> headers. Code is MIT-licensed and rules are CC BY 4.0 on <a href="${REPO_URL}">GitHub</a>.</p>
      </article>
    </div>
  `;

  return renderLayout({
    title: "About CivicDesk",
    description:
      "How CivicDesk turns open, tested government rules into plain-language next steps with zero data tracking.",
    safetySensitive: false,
    surface: "reference",
    routePath: "/about/",
    bodyHtml: body,
    assets,
  });
}

export function renderNotFoundPage(assets?: AssetPaths): string {
  const body = `
    <h1>Page not found.</h1>
    <p class="cd-lead">This page moved or doesn't exist. Start again from the home page.</p>
    <div class="cd-tools-row">
      <a class="cd-btn" href="/">${renderIcon("home", "cd-icon-sm")}<span>Go to home page</span></a>
    </div>
  `;

  return renderLayout({
    title: "Page Not Found",
    description: "Start again from the CivicDesk home page.",
    safetySensitive: false,
    surface: "reference",
    routePath: "/404.html",
    bodyHtml: body,
    assets,
  });
}
