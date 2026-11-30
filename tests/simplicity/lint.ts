import fs from "node:fs";
import path from "node:path";
import zlib from "node:zlib";

const DIST = path.resolve(process.cwd(), "dist");
const MAX_TRANSFER_BYTES = 50 * 1024; // 50 KB total HTML + CSS + JS budget (and gzipped + fonts wire budget)
const SAFETY_ROUTES = new Set(["/or/safety-lease/", "/or/id-records/"]);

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

function main(): void {
  const cssBuf = fs.readFileSync(path.join(DIST, "assets/site.css"));
  const jsBuf = fs.readFileSync(path.join(DIST, "assets/app.js"));
  const cssSize = cssBuf.length;
  const jsSize = jsBuf.length;
  const cssGzip = zlib.gzipSync(cssBuf).length;
  const jsGzip = zlib.gzipSync(jsBuf).length;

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

  const doubleNegPatterns = [
    /\bnot\s+un[a-z]+\b/i,
    /\bcannot\s+fail\s+to\b/i,
    /\bno\s+non-[a-z]+\b/i,
  ];

  for (const file of files) {
    const html = fs.readFileSync(file, "utf8");
    const route = toRoute(file);
    const htmlBuf = Buffer.from(html, "utf8");
    const htmlSize = htmlBuf.length;
    const totalBytes = htmlSize + cssSize + jsSize;
    const wireBytes = zlib.gzipSync(htmlBuf).length + cssGzip + jsGzip + fontBytes;

    if (totalBytes > MAX_TRANSFER_BYTES) {
      errors.push(
        `${route}: transfer budget exceeded (${totalBytes} bytes > ${MAX_TRANSFER_BYTES})`
      );
    }
    if (wireBytes > MAX_TRANSFER_BYTES) {
      errors.push(
        `${route}: wire transfer budget with fonts exceeded (${wireBytes} bytes > ${MAX_TRANSFER_BYTES})`
      );
    }

    // Check contextual Quick Exit scoping strictly
    const hasExit = html.includes('data-cd-exit="true"');
    const shouldHaveExit = SAFETY_ROUTES.has(route);
    if (hasExit && !shouldHaveExit) {
      errors.push(`${route}: Quick Exit MUST NOT appear on neutral route`);
    }
    if (!hasExit && shouldHaveExit) {
      errors.push(`${route}: Quick Exit MUST appear on safety_sensitive route`);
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
    if (surface === "question" && words > 60) {
      errors.push(`${route}: question screen visible word count ${words} > 60`);
    }
    if (surface === "action-pass" && words > 150) {
      errors.push(`${route}: action-pass visible word count ${words} > 150`);
    }

    // Check double negatives in visible text
    for (const pat of doubleNegPatterns) {
      if (pat.test(visibleText)) {
        errors.push(`${route}: double negative matched (${pat}) in visible copy`);
      }
    }

    // Check interactive elements never rely on icon alone
    const interactiveRegex = /<(a|button)\b[^>]*>([\s\S]*?)<\/\1>/gi;
    let m: RegExpExecArray | null;
    while ((m = interactiveRegex.exec(html)) !== null) {
      const inner = m[2];
      if (/<svg\b/i.test(inner) && stripTags(inner).length === 0) {
        errors.push(`${route}: icon-only interactive <${m[1]}> found`);
      }
    }

    // Check choice titles (<= 5 words) and step labels (<= 17 words)
    const tileTitleRegex = /<span class="cd-tile-title">([\s\S]*?)<\/span>/gi;
    while ((m = tileTitleRegex.exec(visibleMainHtml)) !== null) {
      const tWords = countWords(stripTags(m[1]));
      if (tWords > 5) {
        errors.push(`${route}: choice tile title too long (${tWords} words): "${stripTags(m[1])}"`);
      }
    }

    const stepRegex = /<p class="cd-step-title">([\s\S]*?)<\/p>/gi;
    while ((m = stepRegex.exec(visibleMainHtml)) !== null) {
      const sWords = countWords(stripTags(m[1]));
      if (sWords > 17) {
        errors.push(`${route}: action step too long (${sWords} words): "${stripTags(m[1])}"`);
      }
    }
  }

  if (errors.length > 0) {
    console.error("SIMPLICITY LINTER FAILED:\n" + errors.map((e) => "  - " + e).join("\n"));
    process.exit(1);
  }

  console.log(
    `Simplicity linter passed across ${files.length} HTML routes (CSS ${cssSize}B + JS ${jsSize}B, all routes <=50KB, all word budgets & Quick Exit scopes valid).`
  );
}

main();
