import dns from "node:dns";
import fs from "node:fs";
import path from "node:path";

dns.setDefaultResultOrder("ipv4first");

const SCAN_DIRS = [
  "registry",
  "packages/civicdesk_core/lib",
  "apps/civicdesk_web/lib",
  "apps/civicdesk_app",
  "docs",
  "src/watchers",
];

const SKIP_DIRS = new Set([
  ".git",
  "node_modules",
  ".dart_tool",
  "build",
  "dist",
  "ephemeral",
  "Pods",
  "assets",
]);

const EXCLUDED_HOSTS = new Set([
  "civicdesk.net",
  "www.civicdesk.net",
  "localhost",
  "127.0.0.1",
  "example.com",
  "www.example.com",
  "example.org",
  "www.example.org",
  "weather.gov",
  "www.weather.gov",
  "generativelanguage.googleapis.com",
  "json-schema.org",
  "schema.org",
  "www.w3.org",
]);

const CONCURRENCY = 8;
const TIMEOUT_MS = 12000;
const MAX_HTML_BYTES = 16384;
const SOFT_404_RE = /\b(404|page not found|file not found|cannot be found)\b/i;

function shouldScanFile(filePath, fileName) {
  if (/\.(ya?ml|dart|md|ts|mts|js|mjs)$/i.test(fileName)) return true;
  if (
    /\.json$/i.test(fileName) &&
    filePath.split(path.sep).join("/").startsWith("registry/attestations/")
  ) {
    return true;
  }
  return false;
}

function walk(dir, out = []) {
  if (!fs.existsSync(dir)) return out;
  for (const ent of fs.readdirSync(dir, { withFileTypes: true })) {
    if (ent.isDirectory() && SKIP_DIRS.has(ent.name)) continue;
    const p = path.join(dir, ent.name);
    if (ent.isDirectory()) walk(p, out);
    else if (shouldScanFile(p, ent.name)) out.push(p);
  }
  return out;
}

function cleanUrl(raw) {
  let u = raw.replace(/[.,;:\]]+$/, "");
  // Strip unbalanced trailing ')' (e.g., markdown links), while keeping '(Adult).pdf'
  while (u.endsWith(")")) {
    const opens = (u.match(/\(/g) || []).length;
    const closes = (u.match(/\)/g) || []).length;
    if (closes > opens) u = u.slice(0, -1);
    else break;
  }
  return u;
}

function isExcluded(urlStr) {
  if (urlStr.includes("${") || urlStr.includes("{{")) return true;
  try {
    const parsed = new URL(urlStr);
    const host = parsed.hostname.toLowerCase();
    if (EXCLUDED_HOSTS.has(host)) return true;
    if (
      host.endsWith(".example.gov") ||
      host.endsWith(".example.org") ||
      host.endsWith(".example")
    ) {
      return true;
    }
    if (
      host === "github.com" &&
      parsed.pathname.toLowerCase().startsWith("/radiofreelove/civicdesk")
    ) {
      return true;
    }
    return false;
  } catch {
    return true;
  }
}

const rootMarkdownFiles = fs
  .readdirSync(".")
  .filter((name) => /\.md$/i.test(name) && fs.statSync(name).isFile())
  .sort();

const scanFiles = [
  ...rootMarkdownFiles,
  ...SCAN_DIRS.flatMap((dir) => walk(dir)),
];

const urlToFiles = new Map();
for (const file of scanFiles) {
  const content = fs.readFileSync(file, "utf8");
  const matches = content.match(/https?:\/\/[^\s"'`<>]+/g) || [];
  for (const raw of matches) {
    const url = cleanUrl(raw);
    if (isExcluded(url)) continue;
    if (!urlToFiles.has(url)) urlToFiles.set(url, new Set());
    urlToFiles.get(url).add(file);
  }
}

const urls = [...urlToFiles.keys()].sort();
console.log(`Checking ${urls.length} unique external URLs (concurrency=${CONCURRENCY})...`);

async function readHeadText(body, maxBytes) {
  if (!body) return "";
  const reader = body.getReader();
  const chunks = [];
  let total = 0;
  try {
    while (total < maxBytes) {
      const { done, value } = await reader.read();
      if (done || !value) break;
      const slice = value.subarray(0, maxBytes - total);
      chunks.push(slice);
      total += slice.byteLength;
    }
  } finally {
    await reader.cancel().catch(() => {});
  }
  return Buffer.concat(chunks).toString("utf8");
}

async function checkOne(url, attempt = 0) {
  try {
    const res = await fetch(url, {
      method: "GET",
      redirect: "follow",
      signal: AbortSignal.timeout(TIMEOUT_MS),
      headers: {
        "User-Agent":
          "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36",
        Accept:
          "text/html,application/xhtml+xml,application/pdf;q=0.9,*/*;q=0.8",
        "Accept-Language": "en-US,en;q=0.9",
      },
    });

    const contentType = (res.headers.get("content-type") || "").toLowerCase();
    const status = res.status;

    if (status === 403 || status === 429) {
      await res.body?.cancel().catch(() => {});
      return { url, kind: "waf-warn", status, detail: `HTTP ${status} (WAF)` };
    }

    if (status === 404 || status === 410 || status >= 500) {
      await res.body?.cancel().catch(() => {});
      return { url, kind: "fail", status, detail: `HTTP ${status}` };
    }

    if (contentType.includes("text/html")) {
      const head = await readHeadText(res.body, MAX_HTML_BYTES);
      const titleMatch = head.match(/<title[^>]*>([\s\S]*?)<\/title>/i);
      const title = titleMatch ? titleMatch[1].replace(/\s+/g, " ").trim() : "";
      if (title && SOFT_404_RE.test(title)) {
        return {
          url,
          kind: "fail",
          status,
          detail: `Soft-404 <title>: "${title}"`,
        };
      }
      return { url, kind: "ok", status, detail: title ? `OK (${status})` : `OK (${status})` };
    } else {
      await res.body?.cancel().catch(() => {});
      return { url, kind: "ok", status, detail: `OK (${status}, ${contentType || "binary"})` };
    }
  } catch (err) {
    const code = err?.cause?.code || err?.name || err?.message || String(err);
    if (attempt < 2 && /TIMEOUT|ETIMEDOUT|ECONNRESET/i.test(code)) {
      await new Promise((r) => setTimeout(r, 1500 * (attempt + 1)));
      return checkOne(url, attempt + 1);
    }
    return {
      url,
      kind: "fail",
      status: 0,
      detail: code,
    };
  }
}

const hostLocks = new Map();
function withHostLock(url, fn) {
  const host = new URL(url).hostname;
  const prev = hostLocks.get(host) || Promise.resolve();
  const next = prev.then(fn, fn);
  hostLocks.set(host, next.catch(() => {}));
  return next;
}
const results = new Array(urls.length);
let cursor = 0;

async function worker() {
  while (true) {
    const idx = cursor++;
    if (idx >= urls.length) return;
    results[idx] = await withHostLock(urls[idx], () => checkOne(urls[idx]));
  }
}

await Promise.all(Array.from({ length: CONCURRENCY }, () => worker()));

const wafWarns = results.filter((r) => r.kind === "waf-warn");
const failures = results.filter((r) => r.kind === "fail");
const oks = results.filter((r) => r.kind === "ok");

for (const w of wafWarns) {
  console.log(`[WAF-WARN] ${w.status} ${w.url}`);
}
for (const f of failures) {
  const files = [...(urlToFiles.get(f.url) || [])].join(", ");
  console.error(`[FAIL] ${f.detail} ${f.url} (in: ${files})`);
}

console.log(
  `\nSummary: ${oks.length} OK, ${wafWarns.length} WAF-WARN, ${failures.length} FAIL (total ${results.length})`,
);

if (failures.length > 0) {
  process.exit(1);
}
