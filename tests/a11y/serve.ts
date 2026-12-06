import http from "node:http";
import fs from "node:fs";
import path from "node:path";

const DIST = path.resolve(process.cwd(), "dist");
const PORT = Number(process.env.PORT ?? 4173);

const MIME: Record<string, string> = {
  ".html": "text/html; charset=utf-8",
  ".css": "text/css; charset=utf-8",
  ".js": "application/javascript; charset=utf-8",
  ".json": "application/json; charset=utf-8",
  ".txt": "text/plain; charset=utf-8",
  ".xml": "application/xml; charset=utf-8",
  ".svg": "image/svg+xml",
  ".png": "image/png",
  ".ico": "image/x-icon",
  ".woff2": "font/woff2",
  ".pdf": "application/pdf",
};

interface HeaderOp {
  name: string;
  value?: string;
  detach?: boolean;
}

interface HeaderRule {
  regex: RegExp;
  ops: HeaderOp[];
}

interface RedirectRule {
  regex: RegExp;
  target: string;
  status: number;
}

function patternToRegex(pattern: string): RegExp {
  const escaped = pattern
    .replace(/[.+?^${}()|[\]\\]/g, "\\$&")
    .replace(/\*/g, "(.*)");
  return new RegExp(`^${escaped}$`);
}

function loadHeadersFile(filePath: string): HeaderRule[] {
  if (!fs.existsSync(filePath)) return [];
  const lines = fs.readFileSync(filePath, "utf8").split(/\r?\n/);
  const rules: HeaderRule[] = [];
  let current: HeaderRule | null = null;

  for (const rawLine of lines) {
    const trimmed = rawLine.trim();
    if (!trimmed || trimmed.startsWith("#")) continue;
    if (/^\s/.test(rawLine)) {
      if (!current) continue;
      if (trimmed.startsWith("!")) {
        const detachName = trimmed.slice(1).trim();
        if (detachName) {
          current.ops.push({ name: detachName, detach: true });
        }
        continue;
      }
      const colonIdx = trimmed.indexOf(":");
      if (colonIdx > 0) {
        const name = trimmed.slice(0, colonIdx).trim();
        const value = trimmed.slice(colonIdx + 1).trim();
        current.ops.push({ name, value });
      }
    } else {
      current = { regex: patternToRegex(trimmed), ops: [] };
      rules.push(current);
    }
  }
  return rules;
}

function loadRedirectsFile(filePath: string): RedirectRule[] {
  if (!fs.existsSync(filePath)) return [];
  const lines = fs.readFileSync(filePath, "utf8").split(/\r?\n/);
  const rules: RedirectRule[] = [];
  for (const rawLine of lines) {
    const trimmed = rawLine.trim();
    if (!trimmed || trimmed.startsWith("#")) continue;
    const parts = trimmed.split(/\s+/);
    if (parts.length >= 2) {
      const [source, target, statusStr] = parts;
      const status = statusStr ? Number(statusStr) || 301 : 301;
      rules.push({ regex: patternToRegex(source), target, status });
    }
  }
  return rules;
}

const headerRules = loadHeadersFile(path.join(DIST, "_headers"));
const redirectRules = loadRedirectsFile(path.join(DIST, "_redirects"));

function resolveHeadersForPath(urlPath: string, extra: Record<string, string>): Record<string, string> {
  const merged = new Map<string, { name: string; value: string }>();
  for (const rule of headerRules) {
    if (rule.regex.test(urlPath)) {
      for (const op of rule.ops) {
        const key = op.name.toLowerCase();
        if (op.detach) {
          merged.delete(key);
        } else if (op.value !== undefined) {
          const existing = merged.get(key);
          merged.set(key, {
            name: existing?.name ?? op.name,
            value: existing ? `${existing.value}, ${op.value}` : op.value,
          });
        }
      }
    }
  }
  const out: Record<string, string> = {};
  for (const { name, value } of merged.values()) {
    out[name] = value;
  }
  return { ...out, ...extra };
}

const server = http.createServer((req, res) => {
  const urlPath = (req.url ?? "/").split("?")[0];

  for (const rule of redirectRules) {
    const match = rule.regex.exec(urlPath);
    if (match) {
      const location = rule.target.replaceAll(":splat", match[1] ?? "");
      res.writeHead(
        rule.status,
        resolveHeadersForPath(urlPath, { Location: location })
      );
      res.end();
      return;
    }
  }

  let filePath = path.join(DIST, urlPath);
  if (fs.existsSync(filePath) && fs.statSync(filePath).isDirectory()) {
    filePath = path.join(filePath, "index.html");
  }
  if (!fs.existsSync(filePath)) {
    const notFound = path.join(DIST, "404.html");
    res.writeHead(
      404,
      resolveHeadersForPath(urlPath, { "Content-Type": "text/html; charset=utf-8" })
    );
    res.end(fs.existsSync(notFound) ? fs.readFileSync(notFound) : "Not found");
    return;
  }
  const ext = path.extname(filePath);
  res.writeHead(
    200,
    resolveHeadersForPath(urlPath, {
      "Content-Type": MIME[ext] ?? "application/octet-stream",
    })
  );
  fs.createReadStream(filePath).pipe(res);
});

server.listen(PORT, "127.0.0.1", () => {
  console.log(`Static test server listening on http://127.0.0.1:${PORT}`);
});
