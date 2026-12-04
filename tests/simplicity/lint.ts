import fs from "node:fs";
import path from "node:path";
import zlib from "node:zlib";
import { parse as parseYaml } from "yaml";

const DIST = path.resolve(process.cwd(), "dist");
const MAX_WIRE_BYTES = 50 * 1024; // <= 50 KB wire transfer budget (gzip HTML + gzip CSS + gzip JS + woff2 fonts)

interface IndexManifest {
  assets: {
    css: string;
    theme_init_js: string;
    js: string;
    favicon: string;
    favicon_ico?: string;
  };
  workflows: Array<{
    workflow_id: string;
    safety_sensitive: boolean;
    url: string;
  }>;
}

function walkHtml(dir: string): string[] {
  const out: string[] = [];
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    const full = path.join(dir, entry.name);
    if (entry.isDirectory()) out.push(...walkHtml(full));
    else if (entry.name.endsWith(".html")) out.push(full);
  }
  return out.sort();
}

function stripTags(html: string): string {
  return html
    .replace(/<svg[\s\S]*?<\/svg>/gi, " ")
    .replace(/<script[\s\S]*?<\/script>/gi, " ")
    .replace(/<style[\s\S]*?<\/style>/gi, " ")
    .replace(/<[^>]+>/g, " ")
    .replace(/&#8209;/g, "-")
    .replace(/&nbsp;/g, " ")
    .replace(/&amp;/g, "&")
    .replace(/&lt;/g, "<")
    .replace(/&gt;/g, ">")
    .replace(/&quot;/g, '"')
    .replace(/&#39;/g, "'")
    .replace(/&rarr;/g, " ")
    .replace(/&middot;/g, " ")
    .replace(/\s+/g, " ")
    .trim();
}

function countWords(text: string): number {
  if (!text.trim()) return 0;
  return text.trim().split(/\s+/).length;
}

// ---------------------------------------------------------------------------
// Audit P0: safety_sensitive routes must never be written to disk cache.
// ---------------------------------------------------------------------------
function escapeRegex(s: string): string {
  return s.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
}

function auditSafetyNoStore(safetyRoutes: Set<string>, errors: string[]): number {
  const headersPath = path.join(DIST, "_headers");
  if (!fs.existsSync(headersPath)) {
    errors.push("dist/_headers missing (safety_sensitive no-store policy cannot ship)");
    return 0;
  }
  const text = fs.readFileSync(headersPath, "utf8");
  let ok = 0;
  for (const route of safetyRoutes) {
    const base = route.replace(/\/+$/, "");
    const block = new RegExp(
      `^${escapeRegex(base)}/\\*[ \\t]*\\r?\\n(?:[ \\t]+[^\\n]*\\r?\\n)*?[ \\t]+Cache-Control:[ \\t]*no-store[ \\t]*$`,
      "m"
    );
    if (block.test(text)) ok++;
    else errors.push(`${route}: safety_sensitive route lacks "Cache-Control: no-store" in dist/_headers`);
  }
  return ok;
}

// ---------------------------------------------------------------------------
// Audit P1(b): DOM-injected Phase 2 packet copy (src/client/vault_packet.ts)
// is classified as a Layer 2 form workspace (it mounts inside a collapsed
// <details>). Deterministic hard gates: static panel chrome <= 150 words and
// every registry field label / portal label <= 12 words. Per-form rendered
// totals are reported for visibility only.
//
// Counted per form panel: every string/template literal flowing into
// `.textContent =` or `createTextNode(...)` inside `renderPanel` (ternary /
// `??` alternatives count only their longest branch; each `${...}` counts as
// one word), the single longest transient `setStatus(...)` line, plus the
// registry-driven copy the panel renders for that form (title, cite, safety
// note, sibling selector titles, field labels (once) + "Include", withheld
// reasons, portal labels, notice heading/recipient/signature labels).
// Excluded (Layer 2 / user document): the collapsed `.civicbundle` <details>
// body and the interpolated statutory notice body paragraphs, which are the
// user's own printable document preview (reported, not gated).
// ---------------------------------------------------------------------------
const VAULT_PACKET_SRC = path.resolve(process.cwd(), "src/client/vault_packet.ts");
const FORMS_DIR = path.resolve(process.cwd(), "registry/forms");
const LAYER1_MAX_WORDS = 150;
const MAX_FIELD_LABEL_WORDS = 12;
const LITERAL_RE = /"((?:[^"\\\n]|\\.)*)"|'((?:[^'\\\n]|\\.)*)'|`((?:[^`\\]|\\.)*)`/g;

interface FormField {
  field_id: string;
  label: string;
  portal_field_label?: string;
  deeming_reason?: string;
  deemed_not_required_when?: unknown;
}
interface FormSpec {
  form_id: string;
  title: string;
  short_title: string;
  cite: string;
  target_type: string;
  workflow_ids: string[];
  safety_sensitive?: boolean;
  shared_computer_warning?: string;
  required_fields?: string[];
  redacted_by_default_fields?: string[];
  notice_template?: {
    heading: string;
    statutory_recipient_label: string;
    signature_label: string;
    body_paragraphs: string[];
  } | null;
  fields: FormField[];
}

function literalVisibleWords(raw: string): number {
  return countWords(raw.replace(/\$\{[^}]*\}/g, " X ").replace(/_{3,}/g, " "));
}

function literalsIn(expr: string): number[] {
  const out: number[] = [];
  const re = new RegExp(LITERAL_RE.source, "g");
  let m: RegExpExecArray | null;
  while ((m = re.exec(expr)) !== null) {
    out.push(literalVisibleWords(m[1] ?? m[2] ?? m[3] ?? ""));
  }
  return out;
}

/** Visible words an expression can render: one branch for `?:`/`??`, else the sum. */
function expressionWords(expr: string): number {
  const lits = literalsIn(expr);
  if (lits.length === 0) return 0;
  const skeleton = expr.replace(new RegExp(LITERAL_RE.source, "g"), '""');
  return /\?\?|\?(?![.?])/.test(skeleton)
    ? Math.max(...lits)
    : lits.reduce((a, b) => a + b, 0);
}

function matchAll(re: RegExp, src: string): string[] {
  const out: string[] = [];
  let m: RegExpExecArray | null;
  while ((m = re.exec(src)) !== null) out.push(m[1]);
  return out;
}

interface VaultPanelReport {
  chromeWords: number;
  maxPanelWords: number;
  maxPanelForm: string;
  maxNoticeBodyWords: number;
  formsChecked: number;
  fieldLabelsChecked: number;
  maxFieldLabelWords: number;
}

function auditVaultPanelCopy(errors: string[]): VaultPanelReport | null {
  if (!fs.existsSync(VAULT_PACKET_SRC)) return null;
  const src = fs.readFileSync(VAULT_PACKET_SRC, "utf8");
  const start = src.indexOf("const renderPanel = () =>");
  const drawerStart = src.indexOf("cryptoDetails.appendChild(cryptoSum)", start);
  const drawerEnd = src.indexOf("root.appendChild(cryptoDetails)", drawerStart);
  const end = src.indexOf("mountNode.appendChild(root)", drawerEnd);
  if (start < 0 || drawerStart < 0 || drawerEnd < 0 || end < 0) {
    errors.push(
      "src/client/vault_packet.ts: renderPanel/crypto-drawer markers not found; update tests/simplicity/lint.ts so DOM-injected packet copy stays word-capped"
    );
    return null;
  }
  const panelSrc = src.slice(start, end);
  const visibleSrc = src.slice(start, drawerStart) + src.slice(drawerEnd, end);

  let chromeWords = 0;
  let warningFallbackWords = 0;
  for (const expr of matchAll(/\.textContent\s*=\s*([\s\S]*?);/g, visibleSrc)) {
    chromeWords += expressionWords(expr);
  }
  for (const expr of matchAll(/createTextNode\(\s*((?:[^()]|\([^()]*\))*)\)/g, visibleSrc)) {
    if (expr.includes("shared_computer_warning")) {
      warningFallbackWords = expressionWords(expr);
    } else {
      chromeWords += expressionWords(expr);
    }
  }
  const statusWords = matchAll(/setStatus\(\s*((?:[^()]|\([^()]*\))*)\)/g, panelSrc).map(
    expressionWords
  );
  chromeWords += statusWords.length ? Math.max(...statusWords) : 0;

  const defaultReasonWords = Math.max(
    0,
    ...matchAll(/deeming_reason\s*\?\?\s*("(?:[^"\\]|\\.)*")/g, src).map(expressionWords)
  );

  const forms: FormSpec[] = fs.existsSync(FORMS_DIR)
    ? fs
        .readdirSync(FORMS_DIR)
        .filter((f) => f.endsWith(".yaml"))
        .sort()
        .map((f) => parseYaml(fs.readFileSync(path.join(FORMS_DIR, f), "utf8")) as FormSpec)
    : [];

  let maxPanelWords = 0;
  let maxPanelForm = "";
  let maxNoticeBodyWords = 0;
  let fieldLabelsChecked = 0;
  let maxFieldLabelWords = 0;
  for (const form of forms) {
    const siblings = forms.filter((o) =>
      o.workflow_ids.some((w) => form.workflow_ids.includes(w))
    );
    const required = new Set(form.required_fields ?? []);
    const redacted = new Set(form.redacted_by_default_fields ?? []);
    let words = chromeWords;
    words += form.shared_computer_warning
      ? countWords(form.shared_computer_warning)
      : warningFallbackWords;
    if (siblings.length > 1) {
      words += siblings.reduce((a, s) => a + countWords(s.short_title), 0);
    }
    words += countWords(form.title) + countWords(form.cite);
    for (const field of form.fields) {
      const labelWords = countWords(field.label);
      fieldLabelsChecked++;
      for (const [kind, text] of [
        ["label", field.label],
        ["portal_field_label", field.portal_field_label ?? ""],
      ] as const) {
        const n = countWords(text);
        if (n > maxFieldLabelWords) maxFieldLabelWords = n;
        if (n > MAX_FIELD_LABEL_WORDS) {
          errors.push(
            `registry/forms (${form.form_id}.${field.field_id}): ${kind} ${n} words > ${MAX_FIELD_LABEL_WORDS}`
          );
        }
      }
      const disclosedWords =
        labelWords +
        1 +
        (form.target_type === "portal_transfer_sheet"
          ? countWords(field.portal_field_label ?? "") + 1
          : 0);
      const canWithhold =
        field.deemed_not_required_when != null ||
        (redacted.has(field.field_id) && !required.has(field.field_id));
      const withheldWords = canWithhold
        ? labelWords + (field.deeming_reason ? countWords(field.deeming_reason) : defaultReasonWords)
        : 0;
      words += Math.max(disclosedWords, withheldWords);
    }
    if (form.notice_template) {
      const nt = form.notice_template;
      words +=
        countWords(nt.heading) +
        countWords(nt.statutory_recipient_label) +
        countWords(nt.signature_label);
      const bodyWords = nt.body_paragraphs.reduce(
        (a, p) => a + countWords(p.replace(/\{\{[a-z0-9_]+\}\}/g, "X")),
        0
      );
      if (bodyWords > maxNoticeBodyWords) maxNoticeBodyWords = bodyWords;
    }
    if (words > maxPanelWords) {
      maxPanelWords = words;
      maxPanelForm = form.form_id;
    }
    if (
      /\((?:[^()]|\([^()]*\))*(?:ORS|OAR|C\.F\.R\.|U\.S\.C\.)(?:[^()]|\([^()]*\))*\)\s*\(/.test(
        `${form.title} (${form.cite})`
      )
    ) {
      errors.push(
        `registry/forms (${form.form_id}): duplicate citation in "${form.title} (${form.cite})"`
      );
    }
  }
  if (/\bbrowser RAM\b|\bRAM only\b/i.test(panelSrc)) {
    errors.push(
      'src/client/vault_packet.ts: user-facing packet panel copy must not contain "browser RAM" or "RAM only"'
    );
  }
  if (chromeWords > LAYER1_MAX_WORDS) {
    errors.push(
      `src/client/vault_packet.ts: static panel chrome ${chromeWords} words > ${LAYER1_MAX_WORDS}`
    );
  }
  return {
    chromeWords,
    maxPanelWords,
    maxPanelForm,
    maxNoticeBodyWords,
    formsChecked: forms.length,
    fieldLabelsChecked,
    maxFieldLabelWords,
  };
}

function toRoute(filePath: string): string {
  const rel = path.relative(DIST, filePath).replace(/\\/g, "/");
  if (rel === "index.html") return "/";
  if (rel === "404.html") return "/404.html";
  return "/" + rel.replace(/index\.html$/, "");
}

function extractBalancedBlocks(html: string, openRe: RegExp, closeTag: string): string[] {
  const results: string[] = [];
  const flags = openRe.flags.includes("g") ? openRe.flags : openRe.flags + "g";
  const matcher = new RegExp(openRe.source, flags);
  const tagName = closeTag.replace(/[<\/>]/g, "");
  const anyTagRe = new RegExp(`<(\\/)?${tagName}\\b[^>]*>`, "gi");

  let m: RegExpExecArray | null;
  while ((m = matcher.exec(html)) !== null) {
    const startIdx = m.index;
    anyTagRe.lastIndex = startIdx;
    let depth = 0;
    let tm: RegExpExecArray | null;
    while ((tm = anyTagRe.exec(html)) !== null) {
      if (tm[1] === "/") depth--;
      else depth++;
      if (depth === 0) {
        results.push(html.slice(startIdx, anyTagRe.lastIndex));
        break;
      }
    }
  }
  return results;
}

function main(): void {
  const manifestPath = path.join(DIST, "v1/index.json");
  const manifest = JSON.parse(fs.readFileSync(manifestPath, "utf8")) as IndexManifest;

  const cssRel = manifest.assets.css.replace(/^\//, "");
  const themeInitJsRel = manifest.assets.theme_init_js.replace(/^\//, "");
  const jsRel = manifest.assets.js.replace(/^\//, "");
  const faviconRel = manifest.assets.favicon.replace(/^\//, "");

  if (!fs.existsSync(path.join(DIST, faviconRel))) {
    throw new Error(`Missing static favicon at dist/${faviconRel}`);
  }
  if (manifest.assets.favicon_ico) {
    const icoRel = manifest.assets.favicon_ico.replace(/^\//, "");
    if (!fs.existsSync(path.join(DIST, icoRel))) {
      throw new Error(`Missing static ICO favicon at dist/${icoRel}`);
    }
  }

  const cssBuf = fs.readFileSync(path.join(DIST, cssRel));
  const themeInitJsBuf = fs.readFileSync(path.join(DIST, themeInitJsRel));
  const jsBuf = fs.readFileSync(path.join(DIST, jsRel));
  const cssSize = cssBuf.length;
  const themeInitJsSize = themeInitJsBuf.length;
  const jsSize = jsBuf.length;
  const cssGzip = zlib.gzipSync(cssBuf).length;
  const themeInitJsGzip = zlib.gzipSync(themeInitJsBuf).length;
  const jsGzip = zlib.gzipSync(jsBuf).length;

  const safetyRoutes = new Set(
    manifest.workflows.filter((w) => w.safety_sensitive).map((w) => w.url)
  );

  const fontsDir = path.join(DIST, "assets/fonts");
  let fontBytes = 0;
  if (fs.existsSync(fontsDir)) {
    for (const f of fs.readdirSync(fontsDir)) {
      if (f.endsWith(".woff2")) {
        fontBytes += fs.statSync(path.join(fontsDir, f)).size;
      }
    }
  }

  const files = walkHtml(DIST);
  const errors: string[] = [];
  const noStoreOk = auditSafetyNoStore(safetyRoutes, errors);
  const vaultReport = auditVaultPanelCopy(errors);
  let maxWireSeen = 0;
  let maxRawSeen = 0;

  const doubleNegPatterns = [
    /\bnot\s+un[a-z]+\b/i,
    /\bcannot\s+fail\s+to\b/i,
    /\bno\s+non-[a-z]+\b/i,
  ];

  for (const file of files) {
    const html = fs.readFileSync(file, "utf8");
    const route = toRoute(file);
    const htmlBuf = Buffer.from(html, "utf8");
    const rawBytes = htmlBuf.length + cssSize + themeInitJsSize + jsSize;
    const wireBytes =
      zlib.gzipSync(htmlBuf).length + cssGzip + themeInitJsGzip + jsGzip + fontBytes;

    if (wireBytes > maxWireSeen) maxWireSeen = wireBytes;
    if (rawBytes > maxRawSeen) maxRawSeen = rawBytes;

    if (wireBytes > MAX_WIRE_BYTES) {
      errors.push(
        `${route}: wire transfer budget with fonts exceeded (${wireBytes} bytes > ${MAX_WIRE_BYTES})`
      );
    }

    if (!html.includes(`href="${manifest.assets.css}"`)) {
      errors.push(`${route}: missing content-hashed stylesheet ${manifest.assets.css}`);
    }
    if (!html.includes(`src="${manifest.assets.theme_init_js}"`)) {
      errors.push(
        `${route}: missing content-hashed theme init script ${manifest.assets.theme_init_js}`
      );
    }
    if (!html.includes(`src="${manifest.assets.js}"`)) {
      errors.push(`${route}: missing content-hashed script ${manifest.assets.js}`);
    }

    // Check contextual Quick Exit scoping strictly (both skip link + sticky button on safety_sensitive; zero elsewhere)
    const exitMatches = html.match(/data-cd-exit="true"/g) ?? [];
    const shouldHaveExit = safetyRoutes.has(route);
    if (!shouldHaveExit && exitMatches.length > 0) {
      errors.push(
        `${route}: Quick Exit MUST NOT appear on neutral route (found ${exitMatches.length})`
      );
    }
    if (shouldHaveExit) {
      if (exitMatches.length < 2) {
        errors.push(
          `${route}: safety_sensitive route must include both skip-link and sticky Quick Exit controls (found ${exitMatches.length})`
        );
      }
      if (!/class="cd-skip"[^>]*data-cd-exit="true"/.test(html)) {
        errors.push(`${route}: missing top Quick Exit skip link`);
      }
      if (!/class="cd-exit-btn"[^>]*data-cd-exit="true"/.test(html)) {
        errors.push(`${route}: missing sticky Quick Exit button`);
      }
    }

    // Extract <main> and surface tag
    const mainMatch = html.match(
      /<main[^>]*data-cd-surface="([^"]+)"[^>]*>([\s\S]*?)<\/main>/i
    );
    if (!mainMatch) {
      errors.push(`${route}: missing <main data-cd-surface="...">`);
      continue;
    }
    const surface = mainMatch[1];
    const mainHtml = mainMatch[2];

    // Remove collapsed <details> drawers when auditing Layer 0/1 visible word count
    const visibleMainHtml = mainHtml.replace(/<details[\s\S]*?<\/details>/gi, " ");
    const visibleText = stripTags(visibleMainHtml);
    const words = countWords(visibleText);

    if (surface === "front-door" && words > 60) {
      errors.push(`${route}: front-door visible word count ${words} > 60`);
    }
    if (surface === "question") {
      if (words > 60) {
        errors.push(`${route}: question screen visible word count ${words} > 60`);
      }
      const h1Match = visibleMainHtml.match(/<h1\b[^>]*>([\s\S]*?)<\/h1>/i);
      if (h1Match) {
        const promptWords = countWords(stripTags(h1Match[1]));
        if (promptWords > 12) {
          errors.push(
            `${route}: question prompt exceeds 12 words (${promptWords} words): "${stripTags(h1Match[1])}"`
          );
        }
      }
    }
    if (surface === "action-pass" && words > 150) {
      errors.push(`${route}: action-pass visible word count ${words} > 150`);
    }

    // Audit every <section class="cd-pass"> block (including multi-branch safety passes inside <details>)
    const passBlocks = extractBalancedBlocks(
      mainHtml,
      /<section\s+class="cd-pass"(?=\s|>)[^>]*>/i,
      "</section>"
    );
    for (let idx = 0; idx < passBlocks.length; idx++) {
      const visiblePass = passBlocks[idx].replace(/<details[\s\S]*?<\/details>/gi, " ");
      const passWords = countWords(stripTags(visiblePass));
      if (passWords > 150) {
        errors.push(
          `${route} (pass #${idx + 1}): visible Action Pass word count ${passWords} > 150`
        );
      }
      let sm: RegExpExecArray | null;
      const stepRe = /<p class="cd-step-title">([\s\S]*?)<\/p>/gi;
      while ((sm = stepRe.exec(visiblePass)) !== null) {
        const sWords = countWords(stripTags(sm[1]));
        if (sWords > 15) {
          errors.push(
            `${route} (pass #${idx + 1}): action step exceeds 15 words (${sWords} words): "${stripTags(sm[1])}"`
          );
        }
      }
    }

    // Check double negatives in visible text
    for (const pat of doubleNegPatterns) {
      if (pat.test(visibleText)) {
        errors.push(`${route}: double negative matched (${pat}) in visible copy`);
      }
    }

    // Check retired authority/progress/RAM jargon across all rendered HTML (including Layer 2 drawers)
    const fullHtmlText = stripTags(html);
    for (const [label, pat] of [
      ["Varies by step", /\bVaries by step\b/i],
      ["See each step below", /\bSee each step below\b/i],
      ["Look at the label on each step below", /\bLook at the label on each step below\b/i],
      ["Step X of Y done", /\bStep \d+ of \d+ done\b/i],
      ["browser RAM", /\bbrowser RAM\b/i],
      ["RAM only", /\bRAM only\b/i],
    ] as const) {
      if (pat.test(fullHtmlText)) {
        errors.push(`${route}: retired copy "${label}" found in compiled HTML`);
      }
    }

    // Check interactive elements never rely on icon alone & decorative SVGs carry aria-hidden="true"
    const interactiveRegex = /<(a|button)\b[^>]*>([\s\S]*?)<\/\1>/gi;
    let m: RegExpExecArray | null;
    while ((m = interactiveRegex.exec(html)) !== null) {
      const inner = m[2];
      if (/<svg\b/i.test(inner) && stripTags(inner).length === 0) {
        errors.push(`${route}: icon-only interactive <${m[1]}> found`);
      }
    }

    const svgTagRegex = /<svg\b([^>]*)>/gi;
    while ((m = svgTagRegex.exec(html)) !== null) {
      const attrs = m[1];
      const isImg = /\brole="img"/.test(attrs);
      const isHidden = /\baria-hidden="true"/.test(attrs);
      if (!isImg && !isHidden) {
        errors.push(`${route}: <svg> missing aria-hidden="true" or role="img"`);
      }
      if (isHidden && !/\bviewBox="0 0 24 24"/.test(attrs)) {
        errors.push(`${route}: decorative icon <svg> must use uniform viewBox="0 0 24 24"`);
      }
    }

    // Check choice titles (<= 4 words per CHARTER §4 / T-4)
    const tileTitleRegex = /<span class="cd-tile-title">([\s\S]*?)<\/span>/gi;
    while ((m = tileTitleRegex.exec(visibleMainHtml)) !== null) {
      const tWords = countWords(stripTags(m[1]));
      if (tWords > 4) {
        errors.push(
          `${route}: choice tile title exceeds 4 words (${tWords} words): "${stripTags(m[1])}"`
        );
      }
    }
  }

  if (errors.length > 0) {
    console.error(
      "SIMPLICITY LINTER FAILED:\n" + errors.map((e) => "  - " + e).join("\n")
    );
    process.exit(1);
  }

  console.log(
    `Simplicity linter passed across ${files.length} HTML routes (max wire ${(maxWireSeen / 1024).toFixed(1)} KB <= 50.0 KB incl. ${(fontBytes / 1024).toFixed(1)} KB fonts; max raw ${(maxRawSeen / 1024).toFixed(1)} KB; all Layer 0/1/branch word caps, <=4w choices, <=12w prompts, <=15w steps, SVG rules & Quick Exit scopes valid).`
  );
  console.log(
    `Safety no-store gate passed for ${noStoreOk}/${safetyRoutes.size} safety_sensitive routes in dist/_headers.`
  );
  if (vaultReport) {
    console.log(
      `Vault packet panel (Layer 2 form workspace) gates passed across ${vaultReport.formsChecked} forms: static chrome ${vaultReport.chromeWords}/${LAYER1_MAX_WORDS} words; ${vaultReport.fieldLabelsChecked} fields, max label ${vaultReport.maxFieldLabelWords}/${MAX_FIELD_LABEL_WORDS} words (info: max rendered panel ${vaultReport.maxPanelWords} words on ${vaultReport.maxPanelForm}; notice body preview max ${vaultReport.maxNoticeBodyWords} words).`
    );
  }
}

main();
