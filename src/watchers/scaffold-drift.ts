import fs from "node:fs";
import path from "node:path";
import { parse as parseYaml, stringify as stringifyYaml } from "yaml";

export interface DriftEntryPayload {
  drift_id: string;
  workflow_id: string;
  criterion_id: string;
  observed_date: string;
  actor_type:
    | "agency"
    | "court_clerk"
    | "landlord"
    | "portal"
    | "federal_litigation";
  actor_label: string;
  observed_practice: string;
  legal_requirement: string;
  cite: string;
  source_url: string;
  resolution_status:
    | "resolved_in_rules"
    | "monitoring_in_court"
    | "guidance_updated";
  resolution_summary: string;
  conformance_test_case: string;
}

const VALID_ACTOR_TYPES = new Set([
  "agency",
  "court_clerk",
  "landlord",
  "portal",
  "federal_litigation",
]);
const VALID_STATUSES = new Set([
  "resolved_in_rules",
  "monitoring_in_court",
  "guidance_updated",
]);
const GOV_URL_RE = /^https:\/\/([a-z0-9-]+\.)+(gov|state\.[a-z]{2}\.us)(\/|$)/;

function walkYaml(dir: string): string[] {
  if (!fs.existsSync(dir)) return [];
  const files: string[] = [];
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    const full = path.join(dir, entry.name);
    if (entry.isDirectory()) files.push(...walkYaml(full));
    else if (entry.name.endsWith(".yaml") || entry.name.endsWith(".yml")) {
      files.push(full);
    }
  }
  return files.sort();
}

export function loadRegistryIds(rootDir: string): {
  workflowCriteria: Map<string, Set<string>>;
  caseIds: Set<string>;
} {
  const regDir = path.join(rootDir, "registry");
  const rawWorkflows = new Map<
    string,
    { extends?: string | null; criteria?: Array<{ id: string }> }
  >();
  for (const f of walkYaml(path.join(regDir, "rules"))) {
    const doc = parseYaml(fs.readFileSync(f, "utf8")) as {
      workflow_id: string;
      extends?: string | null;
      criteria?: Array<{ id: string }>;
    };
    rawWorkflows.set(doc.workflow_id, doc);
  }

  const resolveCriteria = (
    id: string,
    seen = new Set<string>()
  ): Set<string> => {
    if (seen.has(id)) return new Set();
    seen.add(id);
    const wf = rawWorkflows.get(id);
    if (!wf) return new Set();
    const out = wf.extends
      ? resolveCriteria(wf.extends, seen)
      : new Set<string>();
    for (const c of wf.criteria ?? []) out.add(c.id);
    return out;
  };

  const workflowCriteria = new Map<string, Set<string>>();
  for (const wfId of rawWorkflows.keys()) {
    workflowCriteria.set(wfId, resolveCriteria(wfId));
  }

  const caseIds = new Set<string>();
  for (const f of walkYaml(path.join(regDir, "tests"))) {
    const suite = parseYaml(fs.readFileSync(f, "utf8")) as {
      cases?: Array<{ id: string }>;
    };
    for (const c of suite.cases ?? []) caseIds.add(c.id);
  }
  return { workflowCriteria, caseIds };
}

export function validateDriftPayload(
  entry: DriftEntryPayload,
  rootDir: string
): void {
  if (!/^[a-z0-9_-]+$/.test(entry.drift_id)) {
    throw new Error(`Invalid drift_id: ${entry.drift_id}`);
  }
  if (!/^\d{4}-\d{2}-\d{2}$/.test(entry.observed_date)) {
    throw new Error(`Invalid observed_date: ${entry.observed_date}`);
  }
  if (!VALID_ACTOR_TYPES.has(entry.actor_type)) {
    throw new Error(`Invalid actor_type: ${entry.actor_type}`);
  }
  if (!VALID_STATUSES.has(entry.resolution_status)) {
    throw new Error(`Invalid resolution_status: ${entry.resolution_status}`);
  }
  if (!GOV_URL_RE.test(entry.source_url)) {
    throw new Error(`source_url must be primary .gov or state.*.us URL: ${entry.source_url}`);
  }
  if (!/^[A-Z0-9-]+$/.test(entry.conformance_test_case)) {
    throw new Error(`Invalid conformance_test_case: ${entry.conformance_test_case}`);
  }
  if (entry.actor_label.length < 3 || entry.actor_label.length > 72) {
    throw new Error("actor_label must be 3..72 characters");
  }
  for (const [k, v] of [
    ["observed_practice", entry.observed_practice],
    ["legal_requirement", entry.legal_requirement],
    ["resolution_summary", entry.resolution_summary],
  ] as const) {
    if (v.length < 10 || v.length > 240) {
      throw new Error(`${k} must be 10..240 characters`);
    }
  }

  const { workflowCriteria, caseIds } = loadRegistryIds(rootDir);
  const criteria = workflowCriteria.get(entry.workflow_id);
  if (!criteria) {
    throw new Error(`Unknown workflow_id "${entry.workflow_id}"`);
  }
  if (!criteria.has(entry.criterion_id)) {
    throw new Error(
      `Unknown criterion_id "${entry.criterion_id}" on "${entry.workflow_id}"`
    );
  }
  if (!caseIds.has(entry.conformance_test_case)) {
    throw new Error(
      `Unknown conformance_test_case "${entry.conformance_test_case}"`
    );
  }
}

export function parseDriftCliArgs(argv: string[]): {
  payload: DriftEntryPayload;
  dryRun: boolean;
} {
  const args = new Map<string, string>();
  let dryRun = false;
  for (let i = 0; i < argv.length; i++) {
    const token = argv[i];
    if (token === "--dry-run") {
      dryRun = true;
      continue;
    }
    if (token.startsWith("--") && i + 1 < argv.length) {
      args.set(token.slice(2), argv[++i]);
    }
  }
  const req = (flag: string): string => {
    const v = args.get(flag);
    if (!v) throw new Error(`Missing required option --${flag}`);
    return v;
  };
  return {
    dryRun,
    payload: {
      drift_id: req("id"),
      workflow_id: req("workflow"),
      criterion_id: req("criterion"),
      observed_date: req("date"),
      actor_type: req("actor-type") as DriftEntryPayload["actor_type"],
      actor_label: req("actor-label"),
      observed_practice: req("observed"),
      legal_requirement: req("requirement"),
      cite: req("cite"),
      source_url: req("url"),
      resolution_status: req("status") as DriftEntryPayload["resolution_status"],
      resolution_summary: req("resolution"),
      conformance_test_case: req("test-case"),
    },
  };
}

if (import.meta.url === `file://${process.argv[1]}`) {
  const rootDir = process.cwd();
  const { payload, dryRun } = parseDriftCliArgs(process.argv.slice(2));
  validateDriftPayload(payload, rootDir);
  const yamlText = stringifyYaml(payload);
  if (dryRun) {
    process.stdout.write(yamlText);
  } else {
    const outPath = path.join(rootDir, "registry", "drift", `${payload.drift_id}.yaml`);
    fs.writeFileSync(outPath, yamlText, "utf8");
    console.log(`Wrote ${path.relative(rootDir, outPath)}`);
  }
}
