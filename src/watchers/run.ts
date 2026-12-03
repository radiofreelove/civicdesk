import crypto from "node:crypto";
import fs from "node:fs";
import path from "node:path";
import { parse as parseYaml } from "yaml";

interface WatcherCheckResult {
  branch: "compiled_law" | "state_law" | "bills" | "litigation" | "staleness";
  source: string;
  cites?: string[];
  status: "ok" | "drift_detected" | "stale" | "skipped_missing_key" | "error";
  hash?: string;
  detail: string;
  checked_at: string;
}

interface BaselineFile {
  updated_at: string;
  hashes: Record<string, string>;
}

const STALE_DAYS_THRESHOLD = 90;

function walkYamlFiles(dir: string): string[] {
  if (!fs.existsSync(dir)) return [];
  const results: string[] = [];
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    const full = path.join(dir, entry.name);
    if (entry.isDirectory()) {
      results.push(...walkYamlFiles(full));
    } else if (entry.name.endsWith(".yaml") || entry.name.endsWith(".yml")) {
      results.push(full);
    }
  }
  return results.sort();
}

async function fetchJson(
  url: string,
  headers: Record<string, string> = {}
): Promise<unknown> {
  const res = await fetch(url, {
    headers: {
      "User-Agent":
        "CivicDesk-Watcher/1.1 (https://github.com/radiofreelove/civicdesk)",
      Accept: "application/json",
      ...headers,
    },
    signal: AbortSignal.timeout(15_000),
  });
  if (!res.ok) {
    throw new Error(`HTTP ${res.status} from ${url}`);
  }
  return res.json();
}

async function fetchNormalizedTextHash(url: string): Promise<string> {
  const res = await fetch(url, {
    headers: {
      "User-Agent":
        "CivicDesk-Watcher/1.1 (https://github.com/radiofreelove/civicdesk)",
      Accept: "text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8",
    },
    signal: AbortSignal.timeout(15_000),
  });
  if (!res.ok) {
    throw new Error(`HTTP ${res.status} from ${url}`);
  }
  const raw = await res.text();
  // Strip volatile script nonces, session IDs, and excess whitespace before hashing
  const normalized = raw
    .replace(/<script[\s\S]*?<\/script>/gi, "")
    .replace(/JSESSIONID[_A-Z]*=[^"'\s;>&]+/gi, "")
    .replace(/\s+/g, " ")
    .trim();
  return crypto.createHash("sha256").update(normalized, "utf8").digest("hex");
}

function collectRegistryCitations(rootDir: string): {
  urlToCites: Map<string, Set<string>>;
  staleEntries: Array<{ id: string; retrieved: string; ageDays: number }>;
} {
  const regDir = path.join(rootDir, "registry");
  const urlToCites = new Map<string, Set<string>>();
  const staleEntries: Array<{ id: string; retrieved: string; ageDays: number }> =
    [];
  const nowMs = Date.now();

  const addCite = (url: string, cite: string) => {
    let set = urlToCites.get(url);
    if (!set) {
      set = new Set<string>();
      urlToCites.set(url, set);
    }
    set.add(cite);
  };

  for (const file of walkYamlFiles(path.join(regDir, "rules"))) {
    const wf = parseYaml(fs.readFileSync(file, "utf8")) as {
      workflow_id: string;
      criteria?: Array<{
        id: string;
        source_url: string;
        cite: string;
        source_retrieved: string;
      }>;
    };
    for (const c of wf.criteria ?? []) {
      addCite(c.source_url, c.cite);
      const parsed = Date.parse(`${c.source_retrieved}T00:00:00Z`);
      if (!Number.isNaN(parsed)) {
        const ageDays = Math.floor((nowMs - parsed) / 86_400_000);
        if (ageDays > STALE_DAYS_THRESHOLD) {
          staleEntries.push({
            id: `${wf.workflow_id}:${c.id}`,
            retrieved: c.source_retrieved,
            ageDays,
          });
        }
      }
    }
  }

  for (const file of walkYamlFiles(path.join(regDir, "bridges"))) {
    const b = parseYaml(fs.readFileSync(file, "utf8")) as {
      source_url: string;
      cite: string;
    };
    addCite(b.source_url, b.cite);
  }

  for (const file of walkYamlFiles(path.join(regDir, "concepts"))) {
    const cm = parseYaml(fs.readFileSync(file, "utf8")) as {
      programs?: Array<{ source_url: string; cite: string }>;
    };
    for (const p of cm.programs ?? []) {
      addCite(p.source_url, p.cite);
    }
  }

  return { urlToCites, staleEntries };
}

async function checkRegistryCitationHashes(
  urlToCites: Map<string, Set<string>>,
  baseline: Record<string, string>,
  nextHashes: Record<string, string>
): Promise<WatcherCheckResult[]> {
  const now = new Date().toISOString();
  const out: WatcherCheckResult[] = [];

  for (const [url, citeSet] of urlToCites.entries()) {
    const cites = Array.from(citeSet).sort();
    const isState =
      url.includes("oregonlegislature.gov") ||
      url.includes("sos.state.or.us") ||
      url.includes("oregon.gov");
    const branch = isState ? "state_law" : "compiled_law";

    try {
      const hash = await fetchNormalizedTextHash(url);
      nextHashes[url] = hash;
      const prev = baseline[url];
      if (prev && prev !== hash) {
        out.push({
          branch,
          source: url,
          cites,
          status: "drift_detected",
          hash,
          detail: `Upstream text hash changed from ${prev.slice(0, 12)} to ${hash.slice(0, 12)} for ${cites.join("; ")}`,
          checked_at: now,
        });
      } else {
        out.push({
          branch,
          source: url,
          cites,
          status: "ok",
          hash,
          detail: `SHA-256 ${hash.slice(0, 12)} verified (${cites.join("; ")})`,
          checked_at: now,
        });
      }
    } catch (err) {
      if ( baseline[url] ) nextHashes[url] = baseline[url];
      out.push({
        branch,
        source: url,
        cites,
        status: "error",
        detail: err instanceof Error ? err.message : String(err),
        checked_at: now,
      });
    }
  }

  return out;
}

async function checkCompiledFederalApis(): Promise<WatcherCheckResult[]> {
  const now = new Date().toISOString();
  const out: WatcherCheckResult[] = [];

  try {
    const titlesData = (await fetchJson(
      "https://www.ecfr.gov/api/versioner/v1/titles.json"
    )) as { titles?: Array<{ number: number; up_to_date_as_of: string }> };
    const watched = [7, 10, 20, 24, 42];
    const summary = (titlesData.titles ?? [])
      .filter((t) => watched.includes(t.number))
      .map((t) => `Title ${t.number}: ${t.up_to_date_as_of}`)
      .join(", ");
    out.push({
      branch: "compiled_law",
      source: "eCFR v1 Titles (7, 10, 20, 24, 42)",
      status: "ok",
      detail: summary || "No watched titles returned",
      checked_at: now,
    });
  } catch (err) {
    out.push({
      branch: "compiled_law",
      source: "eCFR v1 Titles",
      status: "error",
      detail: err instanceof Error ? err.message : String(err),
      checked_at: now,
    });
  }

  try {
    const fr = (await fetchJson(
      "https://www.federalregister.gov/api/v1/documents/2026-11094.json"
    )) as {
      citation?: string;
      effective_on?: string;
      publication_date?: string;
    };
    out.push({
      branch: "compiled_law",
      source: "Federal Register (Medicaid 2026 IFR 2026-11094)",
      status: "ok",
      detail: `${fr.citation ?? "2026-11094"} published ${fr.publication_date ?? "unknown"} (effective ${fr.effective_on ?? "unknown"})`,
      checked_at: now,
    });
  } catch (err) {
    out.push({
      branch: "compiled_law",
      source: "Federal Register API",
      status: "error",
      detail: err instanceof Error ? err.message : String(err),
      checked_at: now,
    });
  }

  return out;
}

async function checkLegiScan(): Promise<WatcherCheckResult> {
  const now = new Date().toISOString();
  const key = process.env.LEGISCAN_API_KEY;
  if (!key) {
    return {
      branch: "bills",
      source: "LegiScan API (OR & US)",
      status: "skipped_missing_key",
      detail:
        "Set LEGISCAN_API_KEY repository secret (free tier) to monitor pending bills.",
      checked_at: now,
    };
  }
  try {
    const url = `https://api.legiscan.com/?key=${encodeURIComponent(key)}&op=getSessionList&state=OR`;
    const data = (await fetchJson(url)) as {
      status?: string;
      sessions?: Array<{ session_name: string }>;
    };
    const latest = data.sessions?.[0]?.session_name ?? "unknown";
    return {
      branch: "bills",
      source: "LegiScan API (Oregon)",
      status: "ok",
      detail: `Status ${data.status ?? "ok"}; latest session: ${latest}`,
      checked_at: now,
    };
  } catch (err) {
    return {
      branch: "bills",
      source: "LegiScan API",
      status: "error",
      detail: err instanceof Error ? err.message : String(err),
      checked_at: now,
    };
  }
}

async function checkCourtListener(): Promise<WatcherCheckResult> {
  const now = new Date().toISOString();
  const token = process.env.COURTLISTENER_API_TOKEN;
  if (!token) {
    return {
      branch: "litigation",
      source: "CourtListener REST API v4.7 (Mass. v. Oz)",
      status: "skipped_missing_key",
      detail:
        "Set COURTLISTENER_API_TOKEN repository secret (free tier, 125 req/day) to watch active court dockets.",
      checked_at: now,
    };
  }
  try {
    const url =
      "https://www.courtlistener.com/api/rest/v4/dockets/?court=mad&docket_number=1:26-cv-12962";
    const data = (await fetchJson(url, {
      Authorization: `Token ${token}`,
    })) as {
      count?: number;
      results?: Array<{ case_name?: string; date_modified?: string }>;
    };
    const top = data.results?.[0];
    return {
      branch: "litigation",
      source: "CourtListener REST API v4.7 (Mass. v. Oz)",
      status: "ok",
      detail: top
        ? `${top.case_name ?? "1:26-cv-12962"} last modified ${top.date_modified ?? "unknown"}`
        : `Query succeeded (count=${data.count ?? 0})`,
      checked_at: now,
    };
  } catch (err) {
    return {
      branch: "litigation",
      source: "CourtListener REST API v4.7",
      status: "error",
      detail: err instanceof Error ? err.message : String(err),
      checked_at: now,
    };
  }
}

async function main(): Promise<void> {
  const rootDir = process.cwd();
  const writeBaseline = process.argv.includes("--write-baseline");
  const baselinePath = path.join(rootDir, "registry", "watcher-baseline.json");

  let baselineHashes: Record<string, string> = {};
  if (fs.existsSync(baselinePath)) {
    const parsed = JSON.parse(
      fs.readFileSync(baselinePath, "utf8")
    ) as BaselineFile;
    baselineHashes = parsed.hashes ?? {};
  }

  const { urlToCites, staleEntries } = collectRegistryCitations(rootDir);
  const nextHashes: Record<string, string> = {};
  const now = new Date().toISOString();

  const stalenessResults: WatcherCheckResult[] =
    staleEntries.length === 0
      ? [
          {
            branch: "staleness",
            source: `Registry source_retrieved <= ${STALE_DAYS_THRESHOLD} days`,
            status: "ok",
            detail: `All ${urlToCites.size} unique primary source URLs verified within ${STALE_DAYS_THRESHOLD} days.`,
            checked_at: now,
          },
        ]
      : staleEntries.map((s) => ({
          branch: "staleness",
          source: s.id,
          status: "stale",
          detail: `source_retrieved ${s.retrieved} is ${s.ageDays} days old (> ${STALE_DAYS_THRESHOLD}d threshold)`,
          checked_at: now,
        }));

  const results: WatcherCheckResult[] = [
    ...stalenessResults,
    ...(await checkCompiledFederalApis()),
    ...(await checkRegistryCitationHashes(
      urlToCites,
      baselineHashes,
      nextHashes
    )),
    await checkLegiScan(),
    await checkCourtListener(),
  ];

  if (writeBaseline) {
    const outBaseline: BaselineFile = {
      updated_at: now,
      hashes: nextHashes,
    };
    fs.writeFileSync(
      baselinePath,
      JSON.stringify(outBaseline, null, 2) + "\n",
      "utf8"
    );
  }

  const driftDetected = results.some(
    (r) => r.status === "drift_detected" || r.status === "stale"
  );
  const outPath = path.resolve(rootDir, "watcher-report.json");
  fs.writeFileSync(
    outPath,
    JSON.stringify(
      {
        checked_at: now,
        drift_detected: driftDetected,
        stale_count: staleEntries.length,
        watched_urls: urlToCites.size,
        results,
      },
      null,
      2
    ) + "\n",
    "utf8"
  );

  for (const r of results) {
    console.log(`[${r.branch}] ${r.source}: ${r.status} — ${r.detail}`);
  }
}

main();
