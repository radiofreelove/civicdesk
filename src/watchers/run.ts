import fs from "node:fs";
import path from "node:path";

interface WatcherCheckResult {
  branch: "compiled_law" | "bills" | "litigation";
  source: string;
  status: "ok" | "skipped_missing_key" | "error";
  detail: string;
  checked_at: string;
}

async function fetchJson(
  url: string,
  headers: Record<string, string> = {}
): Promise<unknown> {
  const res = await fetch(url, {
    headers: {
      "User-Agent": "CivicDesk-Watcher/1.0 (https://github.com/radiofreelove/civicdesk)",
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

async function checkCompiledLaw(): Promise<WatcherCheckResult[]> {
  const now = new Date().toISOString();
  const out: WatcherCheckResult[] = [];

  try {
    const titlesData = (await fetchJson(
      "https://www.ecfr.gov/api/versioner/v1/titles.json"
    )) as { titles?: Array<{ number: number; up_to_date_as_of: string }> };
    const watched = [7, 10, 24, 42];
    const summary = (titlesData.titles ?? [])
      .filter((t) => watched.includes(t.number))
      .map((t) => `Title ${t.number}: ${t.up_to_date_as_of}`)
      .join(", ");
    out.push({
      branch: "compiled_law",
      source: "eCFR v1 Titles (7, 10, 24, 42)",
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
    )) as { citation?: string; effective_on?: string; publication_date?: string };
    out.push({
      branch: "compiled_law",
      source: "Federal Register (Medicaid 2026 IFR)",
      status: "ok",
      detail: `${fr.citation ?? "2026-11094"} published ${fr.publication_date ?? "unknown"}`,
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
      detail: "Set LEGISCAN_API_KEY repository secret (free tier) to monitor pending bills.",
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
    })) as { count?: number; results?: Array<{ case_name?: string; date_modified?: string }> };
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
  const results: WatcherCheckResult[] = [
    ...(await checkCompiledLaw()),
    await checkLegiScan(),
    await checkCourtListener(),
  ];

  const outPath = path.resolve(process.cwd(), "watcher-report.json");
  fs.writeFileSync(outPath, JSON.stringify({ results }, null, 2), "utf8");
  for (const r of results) {
    console.log(`[${r.branch}] ${r.source}: ${r.status} — ${r.detail}`);
  }
}

main();
