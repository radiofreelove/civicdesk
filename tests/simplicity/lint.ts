import fs from "node:fs";
import path from "node:path";
import zlib from "node:zlib";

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
}

main();
