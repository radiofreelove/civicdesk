import assert from "node:assert/strict";
import crypto from "node:crypto";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import test from "node:test";

import {
  checkCourtListener,
  checkLegiScan,
  checkRegistryCitationHashes,
  collectRegistryCitations,
  extractDasRentCaps,
  extractOrsSessionLawNotes,
  parseCourtListenerDockets,
  verifyBundledFormChecksums,
} from "../../src/watchers/run.js";
import {
  parseDriftCliArgs,
  validateDriftPayload,
} from "../../src/watchers/scaffold-drift.js";

test("extractOrsSessionLawNotes captures ORS Note and session-law chapter citations", () => {
  const sampleHtml = `
    <html><body>
      <h2>ORS 90.324</h2>
      <p>Note: Section 3, chapter 387, Oregon Laws 2025, provides adjustments for 2027.</p>
      <p>Amended 2025 c.387 § 2.</p>
    </body></html>
  `;
  const parsed = extractOrsSessionLawNotes(sampleHtml);
  assert.ok(parsed.noteCount >= 2);
  assert.ok(parsed.markers.some((m) => m.includes("Note:")));
  assert.ok(parsed.markers.some((m) => m.includes("2025 c.387")));
  assert.equal(parsed.sha256.length, 64);
});

test("extractDasRentCaps extracts 2026/2027 statewide rent caps and manufactured cap", () => {
  const sampleHtml = `
    <main>
      <h1>Rent Stabilization</h1>
      <p>For calendar year 2026, the maximum allowable rent increase is 9.5%.</p>
      <p>For calendar year 2027, the maximum allowable rent increase is 10.0%.</p>
      <p>Manufactured dwelling park spaces (>30 spaces) are capped at 6.0%.</p>
    </main>
  `;
  const caps = extractDasRentCaps(sampleHtml);
  assert.equal(caps.capsByYear["2026"], "9.5%");
  assert.equal(caps.capsByYear["2027"], "10.0%");
  assert.equal(caps.manufacturedCap, "6.0%");
});

test("verifyBundledFormChecksums passes on repo assets and detects tampered PDF", () => {
  const realChecks = verifyBundledFormChecksums(process.cwd());
  assert.equal(realChecks.length, 2);
  assert.ok(realChecks.every((c) => c.status === "ok"));

  const tmpDir = fs.mkdtempSync(path.join(os.tmpdir(), "cd-form-hash-"));
  try {
    fs.mkdirSync(path.join(tmpDir, "registry", "forms"), { recursive: true });
    fs.mkdirSync(path.join(tmpDir, "site-root", "assets", "forms"), {
      recursive: true,
    });
    const fakePdfPath = path.join(
      tmpDir,
      "site-root",
      "assets",
      "forms",
      "sample.pdf"
    );
    fs.writeFileSync(fakePdfPath, "%PDF-1.7\n%tampered\n");
    const realHash = crypto
      .createHash("sha256")
      .update("%PDF-1.7\n%original\n")
      .digest("hex");
    fs.writeFileSync(
      path.join(tmpDir, "registry", "forms", "sample.yaml"),
      `form_id: sample\nbundled_pdf_asset: /assets/forms/sample.pdf\nbundled_pdf_sha256: ${realHash}\n`
    );
    const badChecks = verifyBundledFormChecksums(tmpDir);
    assert.equal(badChecks.length, 1);
    assert.equal(badChecks[0].status, "drift_detected");
  } finally {
    fs.rmSync(tmpDir, { recursive: true, force: true });
  }
});

test("checkLegiScan and checkCourtListener return SKIPPED_NO_API_KEY without secrets", async () => {
  const legi = await checkLegiScan({});
  assert.equal(legi.status, "SKIPPED_NO_API_KEY");

  const cl = await checkCourtListener({});
  assert.equal(cl.length, 3);
  assert.ok(cl.every((c) => c.status === "SKIPPED_NO_API_KEY"));
  assert.ok(cl.some((c) => c.source.includes("1:26-cv-12962")));
  assert.ok(cl.some((c) => c.source.includes("6:26-cv-02435")));
  assert.ok(cl.some((c) => c.source.includes("1:25-cv-10313")));
});

test("checkLegiScan tracks per-state dataset hashes and flags session/dataset drift", async () => {
  const baseline: Record<string, string> = {};
  const next1: Record<string, string> = {};
  const first = await checkLegiScan(
    { LEGISCAN_API_KEY: "demo-key" },
    async (url) => ({
      status: "OK",
      sessions: [
        {
          session_id: 2026,
          session_name: url.includes("state=WA") ? "2026 Regular" : "2026 Session",
          dataset_hash: "hash-v1",
        },
      ],
    }),
    baseline,
    next1,
    ["OR", "WA"]
  );
  assert.equal(first.status, "ok");
  assert.ok(next1["legiscan:OR"]);
  assert.ok(next1["legiscan:WA"]);

  const next2: Record<string, string> = {};
  const second = await checkLegiScan(
    { LEGISCAN_API_KEY: "demo-key" },
    async (url) => ({
      status: "OK",
      sessions: [
        {
          session_id: 2026,
          session_name: url.includes("state=WA") ? "2026 Regular" : "2026 Session",
          dataset_hash: url.includes("state=WA") ? "hash-v2-amended" : "hash-v1",
        },
      ],
    }),
    next1,
    next2,
    ["OR", "WA"]
  );
  assert.equal(second.status, "drift_detected");
  assert.match(second.detail, /WA/);
});

test("checkRegistryCitationHashes distinguishes HTTP 404/410 broken_url from WAF HTTP 403", async () => {
  const urlMap = new Map<string, Set<string>>([
    ["https://www.oregon.gov/dead-page", new Set(["ORS 90.100"])],
    ["https://doh.wa.gov/protected-wic", new Set(["7 C.F.R. § 246.7"])],
  ]);
  const res = await checkRegistryCitationHashes(
    urlMap,
    {},
    {},
    async (url) => {
      if (url.includes("dead-page")) {
        throw new Error(`HTTP 404 from ${url}`);
      }
      throw new Error(`HTTP 403 from ${url}`);
    }
  );
  assert.equal(res.length, 2);
  const dead = res.find((r) => r.source.includes("dead-page"));
  const waf = res.find((r) => r.source.includes("protected-wic"));
  assert.equal(dead?.status, "broken_url");
  assert.equal(dead?.branch, "state_law");
  assert.equal(waf?.status, "error");
  assert.equal(waf?.branch, "state_law");
});

test("collectRegistryCitations flags stale dates across facts, bridges, and forms", () => {
  const live = collectRegistryCitations(process.cwd(), Date.parse("2026-12-04T12:00:00Z"));
  assert.equal(live.staleEntries.length, 0);

  const future = collectRegistryCitations(process.cwd(), Date.parse("2027-06-15T12:00:00Z"));
  assert.ok(future.staleEntries.some((s) => s.id.startsWith("fact:")));
  assert.ok(future.staleEntries.some((s) => s.id.startsWith("bridge:")));
  assert.ok(future.staleEntries.some((s) => s.id.startsWith("form:")));
});

test("parseCourtListenerDockets detects docket changes against baseline hash", () => {
  const samplePayload = {
    count: 1,
    results: [
      {
        docket_number: "1:26-cv-12962",
        case_name: "Commonwealth of Massachusetts v. Oz",
        date_last_filing: "2026-10-29",
        date_modified: "2026-10-30T12:00:00Z",
      },
    ],
  };
  const first = parseCourtListenerDockets(
    samplePayload,
    "Mass. v. Oz",
    "1:26-cv-12962"
  );
  assert.equal(first.status, "ok");
  assert.ok(first.hash);

  const changed = parseCourtListenerDockets(
    {
      count: 1,
      results: [
        {
          docket_number: "1:26-cv-12962",
          case_name: "Commonwealth of Massachusetts v. Oz",
          date_last_filing: "2026-12-01",
          date_modified: "2026-12-01T15:00:00Z",
        },
      ],
    },
    "Mass. v. Oz",
    "1:26-cv-12962",
    first.hash
  );
  assert.equal(changed.status, "drift_detected");
});

test("scaffold-drift CLI validates against registry workflow, criterion, and test case", () => {
  const { payload, dryRun } = parseDriftCliArgs([
    "--dry-run",
    "--id",
    "test-drift-entry",
    "--workflow",
    "us-or-family-core",
    "--criterion",
    "or_family_response_benefit_waiver",
    "--date",
    "2026-12-03",
    "--actor-type",
    "court_clerk",
    "--actor-label",
    "Oregon Circuit Court Counter",
    "--observed",
    "Clerk requested paystubs alongside active OHP card.",
    "--requirement",
    "ORS 21.682 allows fee waiver with benefit proof.",
    "--cite",
    "ORS 21.682",
    "--url",
    "https://www.courts.oregon.gov/forms/Pages/fee-waiver.aspx",
    "--status",
    "resolved_in_rules",
    "--resolution",
    "Added OOTS benefit deeming cover sheet.",
    "--test-case",
    "OR-FAM-01",
  ]);
  assert.equal(dryRun, true);
  assert.doesNotThrow(() => validateDriftPayload(payload, process.cwd()));

  assert.throws(
    () =>
      validateDriftPayload(
        { ...payload, conformance_test_case: "NO-SUCH-TEST" },
        process.cwd()
      ),
    /Unknown conformance_test_case/
  );
});

test("vault_packet.ts evalSimpleJsonLogic supports !=, in, !, <, <=, >, >= and throws on unknown operator", async () => {
  const { evalSimpleJsonLogic, importCivicBundle } = await import(
    "../../src/client/vault_packet.js"
  );
  assert.equal(evalSimpleJsonLogic({ "!=": [{ var: "a" }, "x"] }, { a: "y" }), true);
  assert.equal(evalSimpleJsonLogic({ in: [{ var: "a" }, ["x", "y"]] }, { a: "y" }), true);
  assert.equal(evalSimpleJsonLogic({ "!": { "==": [{ var: "a" }, "x"] } }, { a: "y" }), true);
  assert.equal(evalSimpleJsonLogic({ "<": [{ var: "n" }, 10] }, { n: 5 }), true);
  assert.equal(evalSimpleJsonLogic({ "<=": [{ var: "n" }, 5] }, { n: 5 }), true);
  assert.equal(evalSimpleJsonLogic({ ">": [{ var: "n" }, 5] }, { n: 6 }), true);
  assert.equal(evalSimpleJsonLogic({ ">=": [{ var: "n" }, 6] }, { n: 6 }), true);
  assert.throws(
    () => evalSimpleJsonLogic({ bogus: [1, 2] }, {}),
    /Unsupported JSON-Logic operator/
  );
  await assert.rejects(
    () =>
      importCivicBundle(
        JSON.stringify({ format: "civicbundle-v99" }),
        "correct-horse-battery"
      ),
    /Unsupported \.civicbundle format version/
  );
});
