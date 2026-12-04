import assert from "node:assert/strict";
import crypto from "node:crypto";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import test from "node:test";

import {
  checkCourtListener,
  checkLegiScan,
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
  assert.equal(cl.length, 2);
  assert.ok(cl.every((c) => c.status === "SKIPPED_NO_API_KEY"));
  assert.ok(cl.some((c) => c.source.includes("1:26-cv-12962")));
  assert.ok(cl.some((c) => c.source.includes("1:25-cv-10313")));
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
