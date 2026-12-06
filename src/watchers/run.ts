import crypto from "node:crypto";
import fs from "node:fs";
import path from "node:path";
import { parse as parseYaml } from "yaml";

export type WatcherStatus =
  | "ok"
  | "drift_detected"
  | "broken_url"
  | "stale"
  | "SKIPPED_NO_API_KEY"
  | "error";

export interface WatcherCheckResult {
  branch:
    | "compiled_law"
    | "state_law"
    | "bills"
    | "litigation"
    | "forms"
    | "staleness";
  source: string;
  cites?: string[];
  status: WatcherStatus;
  hash?: string;
  detail: string;
  checked_at: string;
}

export interface BaselineFile {
  updated_at: string;
  hashes: Record<string, string>;
}

export interface WatcherReport {
  checked_at: string;
  offline_mode: boolean;
  drift_detected: boolean;
  stale_count: number;
  watched_urls: number;
  results: WatcherCheckResult[];
}

export const STALE_DAYS_THRESHOLD = 90;

export const MONITORED_ORS_CHAPTERS = [
  "021",
  "025",
  "033",
  "090",
  "105",
  "107",
  "432",
  "807",
] as const;

export const MONITORED_LEGISCAN_STATES = ["OR", "WA", "UT", "US"] as const;

export const MONITORED_COURTLISTENER_DOCKETS = [
  {
    docketNumber: "1:26-cv-12962",
    court: "mad",
    label: "Commonwealth of Massachusetts v. Oz (D. Mass.)",
    cite: "42 C.F.R. § 435.554",
  },
  {
    docketNumber: "6:26-cv-02435",
    court: "ord",
    label: "State of Oregon v. Oz (D. Or., OR/WA/MN/NM)",
    cite: "P.L. 119-21 § 71119; 42 C.F.R. §§ 435.550–435.563; CMS SMD #26-006",
  },
  {
    docketNumber: "1:25-cv-10313",
    court: "mad",
    label: "Orr v. Trump (D. Mass. / 1st Cir. 25-1579 / U.S. 25A319)",
    cite: "EO 14168; Trump v. Orr",
  },
] as const;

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

export function sha256Text(input: string): string {
  return crypto.createHash("sha256").update(input, "utf8").digest("hex");
}

export function normalizeHtmlForHash(raw: string): string {
  return raw
    .replace(/<script[\s\S]*?<\/script>/gi, " ")
    .replace(/<style[\s\S]*?<\/style>/gi, " ")
    .replace(/<!--[\s\S]*?-->/g, " ")
    .replace(/<[^>]+>/g, " ")
    .replace(/JSESSIONID[_A-Z]*=[^"'\s;>&]+/gi, "")
    .replace(/\s+/g, " ")
    .trim();
}

export function toProgrammaticWatchUrl(url: string): string {
  const ecfrSec = url.match(
    /^https:\/\/www\.ecfr\.gov\/current\/title-(\d+)\/.*\/section-([0-9A-Za-z.-]+)\/?$/
  );
  if (ecfrSec) {
    return `https://www.ecfr.gov/api/versioner/v1/versions/title-${ecfrSec[1]}.json?section=${ecfrSec[2]}`;
  }
  const ecfrPart = url.match(
    /^https:\/\/www\.ecfr\.gov\/current\/title-(\d+)\/.*\/part-([0-9A-Za-z.-]+)\/?$/
  );
  if (ecfrPart) {
    return `https://www.ecfr.gov/api/versioner/v1/versions/title-${ecfrPart[1]}.json?part=${ecfrPart[2]}`;
  }
  const frDoc = url.match(
    /^https:\/\/www\.federalregister\.gov\/documents\/\d{4}\/\d{2}\/\d{2}\/([0-9A-Za-z-]+)(?:\/|$)/
  );
  if (frDoc) {
    return `https://www.federalregister.gov/api/v1/documents/${frDoc[1]}.json`;
  }
  return url;
}

export function extractOrsSessionLawNotes(html: string): {
  noteCount: number;
  markers: string[];
  sha256: string;
} {
  const plain = html
    .replace(/<script[\s\S]*?<\/script>/gi, " ")
    .replace(/<style[\s\S]*?<\/style>/gi, " ")
    .replace(/<[^>]+>/g, " ")
    .replace(/\s+/g, " ")
    .trim();
  const noteRe =
    /(?:Note:\s*[^.]+\.|20\d{2}\s+c\.\d+(?:\s+§\s*\d+)?)/gi;
  const markers: string[] = [];
  let match: RegExpExecArray | null;
  while ((match = noteRe.exec(plain)) !== null && markers.length < 40) {
    markers.push(match[0].trim());
  }
  return {
    noteCount: markers.length,
    markers,
    sha256: sha256Text(markers.join("\n") || plain),
  };
}

export function extractDasRentCaps(html: string): {
  capsByYear: Record<string, string>;
  manufacturedCap: string | null;
  sha256: string;
} {
  const plain = html
    .replace(/<[^>]+>/g, " ")
    .replace(/\s+/g, " ")
    .trim();
  const capsByYear: Record<string, string> = {};
  const yearCapRe = /\b(202[4-9]|203[0-9])\b[^%]{0,80}?(\d{1,2}\.\d%)/g;
  let m: RegExpExecArray | null;
  while ((m = yearCapRe.exec(plain)) !== null) {
    capsByYear[m[1]] = m[2];
  }
  const mfgMatch = plain.match(
    /(?:manufactured|floating\s+home|marina)[^%]{0,90}?(\d{1,2}\.\d%)/i
  );
  return {
    capsByYear,
    manufacturedCap: mfgMatch ? mfgMatch[1] : null,
    sha256: sha256Text(
      JSON.stringify({
        capsByYear,
        manufacturedCap: mfgMatch ? mfgMatch[1] : null,
      })
    ),
  };
}

export function parseCourtListenerDockets(
  payload: unknown,
  caseLabel: string,
  docketNumber: string,
  baselineHash?: string,
  checkedAt = new Date().toISOString()
): WatcherCheckResult {
  const data = payload as {
    count?: number;
    results?: Array<{
      docket_number?: string;
      case_name?: string;
      date_modified?: string;
      date_last_filing?: string;
      absolute_url?: string;
    }>;
  };
  const top = data.results?.[0];
  if (!top) {
    return {
      branch: "litigation",
      source: `CourtListener v4.7 (${docketNumber})`,
      status: "ok",
      detail: `${caseLabel}: no matching public docket results returned (count=${data.count ?? 0})`,
      checked_at: checkedAt,
    };
  }
  const signature = JSON.stringify({
    docket: top.docket_number ?? docketNumber,
    case_name: top.case_name ?? caseLabel,
    date_last_filing: top.date_last_filing ?? null,
    date_modified: top.date_modified ?? null,
  });
  const hash = sha256Text(signature);
  const changed = Boolean(baselineHash && baselineHash !== hash);
  return {
    branch: "litigation",
    source: `CourtListener v4.7 (${docketNumber})`,
    status: changed ? "drift_detected" : "ok",
    hash,
    detail: changed
      ? `${top.case_name ?? caseLabel} docket activity changed (last filing ${top.date_last_filing ?? "unknown"}, modified ${top.date_modified ?? "unknown"})`
      : `${top.case_name ?? caseLabel} last filing ${top.date_last_filing ?? top.date_modified ?? "verified"} (count=${data.count ?? 1})`,
    checked_at: checkedAt,
  };
}

export function verifyBundledFormChecksums(
  rootDir: string,
  checkedAt = new Date().toISOString(),
  nextHashes?: Record<string, string>
): WatcherCheckResult[] {
  const formsDir = path.join(rootDir, "registry", "forms");
  const out: WatcherCheckResult[] = [];
  for (const file of walkYamlFiles(formsDir)) {
    const form = parseYaml(fs.readFileSync(file, "utf8")) as {
      form_id: string;
      cite?: string;
      bundled_pdf_asset?: string | null;
      bundled_pdf_sha256?: string | null;
    };
    if (!form.bundled_pdf_asset || !form.bundled_pdf_sha256) continue;
    const relPath = form.bundled_pdf_asset.replace(/^\/+/, "");
    const absPath = path.join(rootDir, "site-root", ...relPath.split("/"));
    if (!fs.existsSync(absPath)) {
      out.push({
        branch: "forms",
        source: form.bundled_pdf_asset,
        cites: form.cite ? [form.cite] : undefined,
        status: "drift_detected",
        detail: `Missing bundled official PDF for ${form.form_id} at ${absPath}`,
        checked_at: checkedAt,
      });
      continue;
    }
    const actualSha = crypto
      .createHash("sha256")
      .update(fs.readFileSync(absPath))
      .digest("hex");
    if (nextHashes) {
      nextHashes[`form:${form.bundled_pdf_asset}`] = actualSha;
    }
    if (actualSha !== form.bundled_pdf_sha256) {
      out.push({
        branch: "forms",
        source: form.bundled_pdf_asset,
        cites: form.cite ? [form.cite] : undefined,
        status: "drift_detected",
        hash: actualSha,
        detail: `SHA-256 mismatch for ${form.form_id}: expected ${form.bundled_pdf_sha256}, got ${actualSha}`,
        checked_at: checkedAt,
      });
    } else {
      out.push({
        branch: "forms",
        source: form.bundled_pdf_asset,
        cites: form.cite ? [form.cite] : undefined,
        status: "ok",
        hash: actualSha,
        detail: `Bundled official PDF ${form.form_id} SHA-256 verified (${actualSha.slice(0, 12)})`,
        checked_at: checkedAt,
      });
    }
  }
  return out;
}

export async function fetchJson(
  url: string,
  headers: Record<string, string> = {}
): Promise<unknown> {
  const res = await fetch(url, {
    headers: {
      "User-Agent":
        "CivicDesk-Watcher/2.0 (https://github.com/radiofreelove/civicdesk)",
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

export async function fetchText(url: string): Promise<string> {
  const res = await fetch(url, {
    headers: {
      "User-Agent":
        "CivicDesk-Watcher/2.0 (https://github.com/radiofreelove/civicdesk)",
      Accept: "text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8",
    },
    signal: AbortSignal.timeout(15_000),
  });
  if (!res.ok) {
    throw new Error(`HTTP ${res.status} from ${url}`);
  }
  return res.text();
}

export function collectRegistryCitations(
  rootDir: string,
  nowMs = Date.now()
): {
  urlToCites: Map<string, Set<string>>;
  staleEntries: Array<{ id: string; retrieved: string; ageDays: number }>;
} {
  const regDir = path.join(rootDir, "registry");
  const urlToCites = new Map<string, Set<string>>();
  const staleEntries: Array<{ id: string; retrieved: string; ageDays: number }> =
    [];

  const addCite = (url: string | undefined, cite: string | undefined) => {
    if (!url || !cite) return;
    let set = urlToCites.get(url);
    if (!set) {
      set = new Set<string>();
      urlToCites.set(url, set);
    }
    set.add(cite);
  };

  const checkStaleDate = (id: string, isoDate: string | undefined) => {
    if (!isoDate) return;
    const parsed = Date.parse(`${isoDate}T00:00:00Z`);
    if (Number.isNaN(parsed)) return;
    const ageDays = Math.floor((nowMs - parsed) / 86_400_000);
    if (ageDays > STALE_DAYS_THRESHOLD) {
      staleEntries.push({ id, retrieved: isoDate, ageDays });
    }
  };

  for (const file of walkYamlFiles(path.join(regDir, "rules"))) {
    const wf = parseYaml(fs.readFileSync(file, "utf8")) as {
      workflow_id: string;
      last_verified?: string;
      criteria?: Array<{
        id: string;
        source_url: string;
        cite: string;
        source_retrieved: string;
      }>;
      criterion_overrides?: Array<{
        id: string;
        source_url?: string;
        cite?: string;
        source_retrieved?: string;
      }>;
    };
    checkStaleDate(`workflow:${wf.workflow_id}`, wf.last_verified);
    for (const c of wf.criteria ?? []) {
      addCite(c.source_url, c.cite);
      checkStaleDate(`${wf.workflow_id}:${c.id}`, c.source_retrieved);
    }
    for (const ov of wf.criterion_overrides ?? []) {
      addCite(ov.source_url, ov.cite ?? `${wf.workflow_id}:${ov.id}`);
      checkStaleDate(`${wf.workflow_id}:${ov.id}`, ov.source_retrieved);
    }
  }

  for (const file of walkYamlFiles(path.join(regDir, "facts"))) {
    const fact = parseYaml(fs.readFileSync(file, "utf8")) as {
      fact_id: string;
      last_verified?: string;
      authoritative_source?: {
        url?: string;
        system?: string;
      };
    };
    addCite(
      fact.authoritative_source?.url,
      fact.authoritative_source?.system ?? fact.fact_id
    );
    checkStaleDate(`fact:${fact.fact_id}`, fact.last_verified);
  }

  for (const file of walkYamlFiles(path.join(regDir, "bridges"))) {
    const b = parseYaml(fs.readFileSync(file, "utf8")) as {
      bridge_id: string;
      source_url: string;
      cite: string;
      last_verified?: string;
      state_overrides?: Record<
        string,
        {
          source_url?: string;
          cite?: string;
        }
      >;
    };
    addCite(b.source_url, b.cite);
    checkStaleDate(`bridge:${b.bridge_id}`, b.last_verified);
    for (const [jur, ov] of Object.entries(b.state_overrides ?? {})) {
      addCite(ov.source_url, ov.cite ?? `${b.cite} (${jur})`);
    }
  }

  for (const file of walkYamlFiles(path.join(regDir, "concepts"))) {
    const cm = parseYaml(fs.readFileSync(file, "utf8")) as {
      concept_id: string;
      last_verified?: string;
      programs?: Array<{ source_url: string; cite: string }>;
    };
    checkStaleDate(`concept:${cm.concept_id}`, cm.last_verified);
    for (const p of cm.programs ?? []) {
      addCite(p.source_url, p.cite);
    }
  }

  for (const file of walkYamlFiles(path.join(regDir, "forms"))) {
    const f = parseYaml(fs.readFileSync(file, "utf8")) as {
      source_url: string;
      cite: string;
      source_retrieved?: string;
      form_id: string;
    };
    addCite(f.source_url, f.cite);
    checkStaleDate(`form:${f.form_id}`, f.source_retrieved);
  }

  return { urlToCites, staleEntries };
}

export async function checkRegistryCitationHashes(
  urlToCites: Map<string, Set<string>>,
  baseline: Record<string, string>,
  nextHashes: Record<string, string>,
  textFetcher: typeof fetchText = fetchText
): Promise<WatcherCheckResult[]> {
  const now = new Date().toISOString();
  const out: WatcherCheckResult[] = [];

  for (const [url, citeSet] of urlToCites.entries()) {
    const cites = Array.from(citeSet).sort();
    const isState =
      url.includes("oregonlegislature.gov") ||
      url.includes("sos.state.or.us") ||
      url.includes("oregon.gov") ||
      url.includes("leg.wa.gov") ||
      url.includes(".wa.gov") ||
      url.includes("le.utah.gov") ||
      url.includes(".utah.gov") ||
      url.includes("utcourts.gov");
    const branch = isState ? "state_law" : "compiled_law";

    try {
      const fetchTarget = toProgrammaticWatchUrl(url);
      const html = await textFetcher(fetchTarget);
      let hash = sha256Text(normalizeHtmlForHash(html));
      let extraDetail = "";

      if (url.includes("/bills_laws/ors/ors")) {
        const parsedNotes = extractOrsSessionLawNotes(html);
        hash = parsedNotes.sha256;
        extraDetail = ` (${parsedNotes.noteCount} session-law/Note markers)`;
      } else if (url.includes("rent-stabilization")) {
        const rentCaps = extractDasRentCaps(html);
        hash = rentCaps.sha256;
        extraDetail = ` (caps=${JSON.stringify(rentCaps.capsByYear)}, mfg=${rentCaps.manufacturedCap ?? "n/a"})`;
      }

      nextHashes[url] = hash;
      const prev = baseline[url];
      if (prev && prev !== hash) {
        out.push({
          branch,
          source: url,
          cites,
          status: "drift_detected",
          hash,
          detail: `Upstream content hash changed from ${prev.slice(0, 12)} to ${hash.slice(0, 12)} for ${cites.join("; ")}${extraDetail}`,
          checked_at: now,
        });
      } else {
        out.push({
          branch,
          source: url,
          cites,
          status: "ok",
          hash,
          detail: `SHA-256 ${hash.slice(0, 12)} verified (${cites.join("; ")})${extraDetail}`,
          checked_at: now,
        });
      }
    } catch (err) {
      if (baseline[url]) nextHashes[url] = baseline[url];
      const msg = err instanceof Error ? err.message : String(err);
      const isBroken = /\bHTTP (?:404|410)\b/.test(msg);
      out.push({
        branch,
        source: url,
        cites,
        status: isBroken ? "broken_url" : "error",
        detail: isBroken
          ? `BROKEN PRIMARY LINK (${msg}) for ${cites.join("; ")}`
          : msg,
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
    const watched = [7, 10, 20, 22, 24, 42];
    const summary = (titlesData.titles ?? [])
      .filter((t) => watched.includes(t.number))
      .map((t) => `Title ${t.number}: ${t.up_to_date_as_of}`)
      .join(", ");
    out.push({
      branch: "compiled_law",
      source: "eCFR v1 Titles (7, 10, 20, 22, 24, 42)",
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

export async function checkLegiScan(
  env: Record<string, string | undefined> = process.env,
  jsonFetcher: typeof fetchJson = fetchJson,
  baselineHashes: Record<string, string> = {},
  nextHashes: Record<string, string> = {},
  states: readonly string[] = MONITORED_LEGISCAN_STATES
): Promise<WatcherCheckResult> {
  const now = new Date().toISOString();
  const key = env.LEGISCAN_API_KEY?.trim();
  const stateLabel = states.join(", ");
  if (!key) {
    return {
      branch: "bills",
      source: `LegiScan API (${stateLabel})`,
      status: "SKIPPED_NO_API_KEY",
      detail: `SKIPPED_NO_API_KEY: Set LEGISCAN_API_KEY secret (free tier) to watch ${stateLabel} legislative sessions & dataset hashes.`,
      checked_at: now,
    };
  }
  try {
    const summaries: string[] = [];
    const changedStates: string[] = [];
    const stateHashes: Record<string, string> = {};

    for (const st of states) {
      const url = `https://api.legiscan.com/?key=${encodeURIComponent(key)}&op=getSessionList&state=${encodeURIComponent(st)}`;
      const data = (await jsonFetcher(url)) as {
        status?: string;
        sessions?: Array<{
          session_id?: number;
          session_name?: string;
          dataset_hash?: string;
          session_hash?: string;
        }>;
      };
      const top = data.sessions?.[0];
      const latestName = top?.session_name ?? "unknown";
      const sig = JSON.stringify({
        state: st,
        session_id: top?.session_id ?? null,
        session_name: latestName,
        dataset_hash: top?.dataset_hash ?? top?.session_hash ?? null,
      });
      const stHash = sha256Text(sig);
      const hashKey = `legiscan:${st}`;
      nextHashes[hashKey] = stHash;
      stateHashes[st] = stHash;
      if (baselineHashes[hashKey] && baselineHashes[hashKey] !== stHash) {
        changedStates.push(`${st} (${latestName})`);
      }
      summaries.push(`${st}: ${latestName}`);
    }

    const combinedHash = sha256Text(JSON.stringify(stateHashes));
    const drifted = changedStates.length > 0;
    return {
      branch: "bills",
      source: `LegiScan API (${stateLabel})`,
      status: drifted ? "drift_detected" : "ok",
      hash: combinedHash,
      detail: drifted
        ? `Session/dataset hash changed in ${changedStates.join(", ")} (${summaries.join("; ")})`
        : `Verified sessions (${summaries.join("; ")})`,
      checked_at: now,
    };
  } catch (err) {
    return {
      branch: "bills",
      source: `LegiScan API (${stateLabel})`,
      status: "error",
      detail: err instanceof Error ? err.message : String(err),
      checked_at: now,
    };
  }
}

export async function checkCourtListener(
  env: Record<string, string | undefined> = process.env,
  jsonFetcher: typeof fetchJson = fetchJson,
  baselineHashes: Record<string, string> = {},
  nextHashes: Record<string, string> = {}
): Promise<WatcherCheckResult[]> {
  const now = new Date().toISOString();
  const token = env.COURTLISTENER_API_TOKEN?.trim();
  const out: WatcherCheckResult[] = [];

  for (const target of MONITORED_COURTLISTENER_DOCKETS) {
    const key = `courtlistener:${target.court}:${target.docketNumber}`;
    if (!token) {
      out.push({
        branch: "litigation",
        source: `CourtListener v4.7 (${target.docketNumber})`,
        cites: [target.cite],
        status: "SKIPPED_NO_API_KEY",
        detail: `SKIPPED_NO_API_KEY: Set COURTLISTENER_API_TOKEN for ${target.label}.`,
        checked_at: now,
      });
      continue;
    }
    try {
      const url = `https://www.courtlistener.com/api/rest/v4/dockets/?court=${target.court}&docket_number=${encodeURIComponent(target.docketNumber)}`;
      const data = await jsonFetcher(url, { Authorization: `Token ${token}` });
      const res = parseCourtListenerDockets(
        data,
        target.label,
        target.docketNumber,
        baselineHashes[key],
        now
      );
      res.cites = [target.cite];
      if (res.hash) nextHashes[key] = res.hash;
      out.push(res);
    } catch (err) {
      const msg = err instanceof Error ? err.message : String(err);
      if (msg.includes("HTTP 401") || msg.includes("HTTP 403")) {
        out.push({
          branch: "litigation",
          source: `CourtListener v4.7 (${target.docketNumber})`,
          cites: [target.cite],
          status: "SKIPPED_NO_API_KEY",
          detail: `SKIPPED_NO_API_KEY (${msg})`,
          checked_at: now,
        });
      } else {
        out.push({
          branch: "litigation",
          source: `CourtListener v4.7 (${target.docketNumber})`,
          cites: [target.cite],
          status: "error",
          detail: msg,
          checked_at: now,
        });
      }
    }
  }
  return out;
}

export function buildRadarMarkdown(report: WatcherReport): string {
  const lines = [
    "# CivicDesk Policy Radar Summary",
    "",
    `- Checked at (UTC): \`${report.checked_at}\``,
    `- Mode: \`${report.offline_mode ? "offline-check" : "live-three-branch"}\``,
    `- Drift or staleness detected: \`${report.drift_detected}\``,
    `- Monitored primary URLs: ${report.watched_urls}`,
    "",
    "| Branch | Source | Status | Detail |",
    "| --- | --- | --- | --- |",
    ...report.results.map(
      (r) =>
        `| ${r.branch} | \`${r.source}\` | \`${r.status}\` | ${r.detail.replace(/\|/g, "/")} |`
    ),
    "",
  ];
  return lines.join("\n");
}

async function maybeAppendGeminiCandidateDiff(
  report: WatcherReport,
  markdown: string
): Promise<string> {
  const apiKey = process.env.GEMINI_API_KEY?.trim();
  if (process.env.CI !== "true" || !apiKey || !report.drift_detected) {
    return markdown;
  }
  const drifted = report.results.filter(
    (r) =>
      r.status === "drift_detected" ||
      r.status === "broken_url" ||
      r.status === "stale"
  );
  try {
    const res = await fetch(
      "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent",
      {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          "x-goog-api-key": apiKey,
        },
        body: JSON.stringify({
          contents: [
            {
              parts: [
                {
                  text:
                    "Summarize possible Searchlight YAML & conformance test updates for these statutory/court watcher findings. Keep concise bullet points:\n" +
                    JSON.stringify(drifted, null, 2),
                },
              ],
            },
          ],
        }),
        signal: AbortSignal.timeout(15_000),
      }
    );
    if (!res.ok) return markdown;
    const data = (await res.json()) as {
      candidates?: Array<{ content?: { parts?: Array<{ text?: string }> } }>;
    };
    const text = data.candidates?.[0]?.content?.parts?.[0]?.text?.trim();
    if (!text) return markdown;
    return [
      markdown,
      "## UNTRUSTED CANDIDATE DIFF (REQUIRES HUMAN REVIEW & CONFORMANCE PASS)",
      "",
      "```markdown",
      text,
      "```",
      "",
    ].join("\n");
  } catch {
    return markdown;
  }
}

export async function main(argv = process.argv.slice(2)): Promise<void> {
  const rootDir = process.cwd();
  const offlineCheck = argv.includes("--offline-check");
  const writeBaseline = argv.includes("--write-baseline");
  const primaryBaseline = path.join(
    rootDir,
    "registry",
    "watchers",
    "baseline.json"
  );
  const legacyBaseline = path.join(rootDir, "registry", "watcher-baseline.json");
  const baselinePath = fs.existsSync(primaryBaseline)
    ? primaryBaseline
    : fs.existsSync(legacyBaseline)
      ? legacyBaseline
      : primaryBaseline;

  let baselineHashes: Record<string, string> = {};
  if (fs.existsSync(baselinePath)) {
    const parsed = JSON.parse(
      fs.readFileSync(baselinePath, "utf8")
    ) as BaselineFile;
    baselineHashes = parsed.hashes ?? {};
  }

  const { urlToCites, staleEntries } = collectRegistryCitations(rootDir);
  const nextHashes: Record<string, string> = { ...baselineHashes };
  const now = new Date().toISOString();

  const stalenessResults: WatcherCheckResult[] =
    staleEntries.length === 0
      ? [
          {
            branch: "staleness",
            source: `Registry verification dates <= ${STALE_DAYS_THRESHOLD} days`,
            status: "ok",
            detail: `All ${urlToCites.size} unique primary source URLs and registry files verified within ${STALE_DAYS_THRESHOLD} days.`,
            checked_at: now,
          },
        ]
      : staleEntries.map((s) => ({
          branch: "staleness",
          source: s.id,
          status: "stale",
          detail: `Verification date ${s.retrieved} is ${s.ageDays} days old (> ${STALE_DAYS_THRESHOLD}d threshold)`,
          checked_at: now,
        }));

  const formChecks = verifyBundledFormChecksums(rootDir, now, nextHashes);

  const results: WatcherCheckResult[] = offlineCheck
    ? [...stalenessResults, ...formChecks]
    : [
        ...stalenessResults,
        ...formChecks,
        ...(await checkCompiledFederalApis()),
        ...(await checkRegistryCitationHashes(
          urlToCites,
          baselineHashes,
          nextHashes
        )),
        await checkLegiScan(process.env, fetchJson, baselineHashes, nextHashes),
        ...(await checkCourtListener(
          process.env,
          fetchJson,
          baselineHashes,
          nextHashes
        )),
      ];

  if (writeBaseline) {
    fs.mkdirSync(path.dirname(primaryBaseline), { recursive: true });
    const sortedHashes: Record<string, string> = {};
    for (const key of Object.keys(nextHashes).sort()) {
      sortedHashes[key] = nextHashes[key];
    }
    const outBaseline: BaselineFile = {
      updated_at: now,
      hashes: sortedHashes,
    };
    fs.writeFileSync(
      primaryBaseline,
      JSON.stringify(outBaseline, null, 2) + "\n",
      "utf8"
    );
  }

  const driftDetected = results.some(
    (r) =>
      r.status === "drift_detected" ||
      r.status === "broken_url" ||
      r.status === "stale"
  );
  const report: WatcherReport = {
    checked_at: now,
    offline_mode: offlineCheck,
    drift_detected: driftDetected,
    stale_count: staleEntries.length,
    watched_urls: urlToCites.size,
    results,
  };

  const outPath = path.resolve(rootDir, "watcher-report.json");
  fs.writeFileSync(outPath, JSON.stringify(report, null, 2) + "\n", "utf8");

  const radarMd = await maybeAppendGeminiCandidateDiff(
    report,
    buildRadarMarkdown(report)
  );
  fs.writeFileSync(path.resolve(rootDir, ".radar-report.md"), radarMd, "utf8");

  for (const r of results) {
    console.log(`[${r.branch}] ${r.source}: ${r.status} - ${r.detail}`);
  }
}

if (import.meta.url === `file://${process.argv[1]}`) {
  main().catch((err) => {
    console.error(err instanceof Error ? err.message : String(err));
    process.exit(1);
  });
}
