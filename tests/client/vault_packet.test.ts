import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import test from "node:test";
import { PDFDocument } from "pdf-lib";
import { parse as parseYaml } from "yaml";
import {
  evalJsonLogic,
  evalSimpleJsonLogic,
  evaluateFormDisclosure,
  exportCivicBundle,
  formatPreparedDateForJurisdiction,
  generatePacketPdfBytes,
  importCivicBundle,
  winAnsiSafe,
  wipeVaultMemory,
  type FormDefinition,
} from "../../src/client/vault_packet.js";

test("evalJsonLogic matches Dart JsonLogic semantics across unary/array/dot-path/3-arg operators", () => {
  // Unary ! parity: {"!": {"var": "x"}} and {"!": [{"var": "x"}]} must behave identically
  for (const [val, expected] of [
    [false, true],
    [true, false],
    ["", true],
    ["yes", false],
    [0, true],
    [1, false],
    [null, true],
    [undefined, true],
    [[], true],
    [["a"], false],
  ] as const) {
    const data = val === undefined ? {} : { x: val };
    assert.equal(evalSimpleJsonLogic({ "!": { var: "x" } }, data), expected);
    assert.equal(evalSimpleJsonLogic({ "!": [{ var: "x" }] }, data), expected);
    assert.equal(evalSimpleJsonLogic({ "!!": { var: "x" } }, data), !expected);
    assert.equal(evalSimpleJsonLogic({ "!!": [{ var: "x" }] }, data), !expected);
  }

  // ![] and ![1] (array literal arg vs array value inside var)
  assert.equal(evalSimpleJsonLogic({ "!": [[]] }, {}), true);
  assert.equal(evalSimpleJsonLogic({ "!": [[1]] }, {}), false);

  // var dot-paths, array indices, defaults, empty var, and prototype isolation
  const nested = {
    household: { size: 3, members: ["Ada", "Lin"] },
    empty: "",
  };
  assert.equal(evalJsonLogic({ var: "household.size" }, nested), 3);
  assert.equal(evalJsonLogic({ var: "household.members.1" }, nested), "Lin");
  assert.equal(
    evalJsonLogic({ var: ["household.missing", "fallback"] }, nested),
    "fallback"
  );
  assert.deepEqual(evalJsonLogic({ var: "" }, nested), nested);
  assert.equal(evalJsonLogic({ var: "toString" }, nested), null);
  assert.equal(evalJsonLogic({ var: "constructor" }, nested), null);

  // Loose vs strict equality
  assert.equal(evalSimpleJsonLogic({ "==": ["1", 1] }, {}), true);
  assert.equal(evalSimpleJsonLogic({ "===": ["1", 1] }, {}), false);
  assert.equal(evalSimpleJsonLogic({ "!=": ["1", 1] }, {}), false);
  assert.equal(evalSimpleJsonLogic({ "!==": ["1", 1] }, {}), true);
  assert.equal(evalSimpleJsonLogic({ "===": [{ var: "missing" }, null] }, {}), true);

  // 3-arg chained comparisons and empty string rejection
  assert.equal(evalSimpleJsonLogic({ "<": [1, 2, 3] }, {}), true);
  assert.equal(evalSimpleJsonLogic({ "<": [1, 3, 2] }, {}), false);
  assert.equal(evalSimpleJsonLogic({ "<=": [1, 1, 2] }, {}), true);
  assert.equal(evalSimpleJsonLogic({ ">": [5, 3, 1] }, {}), true);
  assert.equal(evalSimpleJsonLogic({ ">=": [5, 5, 2] }, {}), true);
  assert.equal(evalSimpleJsonLogic({ "<": ["", 1] }, {}), false);
  assert.equal(evalSimpleJsonLogic({ "<=": ["   ", 0] }, {}), false);

  // if / ?: and missing
  assert.equal(
    evalJsonLogic({ if: [{ var: "a" }, "first", { var: "b" }, "second", "else"] }, { a: false, b: true }),
    "second"
  );
  assert.equal(
    evalJsonLogic({ "?:": [false, "yes", "no"] }, {}),
    "no"
  );
  assert.deepEqual(
    evalJsonLogic({ missing: ["a", "empty", "present"] }, { empty: "", present: "ok" }),
    ["a", "empty"]
  );
  assert.deepEqual(
    evalJsonLogic({ missing: [["a", "present"]] }, { present: "ok" }),
    ["a"]
  );

  // in operator (array loose match & string substring)
  assert.equal(evalSimpleJsonLogic({ in: [2, [1, "2", 3]] }, {}), true);
  assert.equal(evalSimpleJsonLogic({ in: ["snap", "ohp-snap-wic"] }, {}), true);

  // Unsupported operator error
  assert.throws(
    () => evalJsonLogic({ bogus_op: [1, 2] }, {}),
    /Unsupported JSON-Logic operator/
  );
});

test("evaluateFormDisclosure gives hasBenefitDeeming precedence over vaultFacts across registry/forms", () => {
  const formsDir = path.resolve(process.cwd(), "registry/forms");
  const feeWaiver = parseYaml(
    fs.readFileSync(path.join(formsDir, "or-ojd-fee-waiver.yaml"), "utf8")
  ) as FormDefinition;

  const spoofedFacts = new Map<string, string>([
    ["applicant_full_name", "Alex Rivera"],
    ["active_means_tested_benefit", "true"],
    ["monthly_gross_wages", "1800"],
  ]);

  // hasBenefitDeeming=false MUST win over spoofed/stale fact key "active_means_tested_benefit"
  const withoutDeeming = evaluateFormDisclosure(feeWaiver, false, spoofedFacts);
  assert.equal(withoutDeeming.benefitDeemingActive, false);
  assert.equal(withoutDeeming.withheld.length, 0);
  assert.ok(
    withoutDeeming.disclosed.some((d) => d.field.field_id === "monthly_gross_wages")
  );

  const withDeeming = evaluateFormDisclosure(feeWaiver, true, spoofedFacts);
  assert.equal(withDeeming.benefitDeemingActive, true);
  assert.equal(withDeeming.withheld.length, 3);
});

test(".civicbundle rejects non-integer iterations, uses plain error copy, and resets benefit_deeming: null", async () => {
  wipeVaultMemory();
  const bundle = await exportCivicBundle("correct-horse-2026", {
    benefitDeeming: true,
  });

  // Non-integer iterations must be rejected
  await assert.rejects(
    importCivicBundle(
      JSON.stringify({ ...bundle, iterations: 600_000.5 }),
      "correct-horse-2026"
    ),
    /Unsupported or downgraded/
  );

  // Bad salt/IV length uses resident-friendly copy without "salt or IV"
  await assert.rejects(
    importCivicBundle(
      JSON.stringify({ ...bundle, salt_b64: "AAAA" }),
      "correct-horse-2026"
    ),
    (err: Error) =>
      err.message === "This .civicbundle file is damaged and cannot be opened." &&
      !/\b(salt|iv)\b/i.test(err.message)
  );

  // Importing a bundle with benefit_deeming: null clears prior benefitDeemingOverride
  await importCivicBundle(JSON.stringify(bundle), "correct-horse-2026");
  const roundTrippedTrue = await exportCivicBundle("correct-horse-2026");
  const innerTrue = JSON.stringify(roundTrippedTrue);
  assert.ok(innerTrue.length > 0);

  const nullBundle = await exportCivicBundle("correct-horse-2026", {
    benefitDeeming: null,
  });
  // First set override to true via import
  await importCivicBundle(JSON.stringify(bundle), "correct-horse-2026");
  // Then import nullBundle: override must reset to null (not stay true)
  await importCivicBundle(JSON.stringify(nullBundle), "correct-horse-2026");
  const exportedAfterNull = await exportCivicBundle("correct-horse-2026");
  // Re-import into another cycle? We can't inspect inner plain directly, so verify via re-encryption after import with known form:
  const formsDir = path.resolve(process.cwd(), "registry/forms");
  const feeWaiver = parseYaml(
    fs.readFileSync(path.join(formsDir, "or-ojd-fee-waiver.yaml"), "utf8")
  ) as FormDefinition;
  // Also verify via explicit round-trip decryption check using WebCrypto
  const decCount = await importCivicBundle(
    JSON.stringify(exportedAfterNull),
    "correct-horse-2026"
  );
  assert.equal(decCount, 0);
  // Ensure exportedAfterNull's ciphertext actually carries benefit_deeming: null by decrypting in test
  const encoder = new TextEncoder();
  const baseKey = await crypto.subtle.importKey(
    "raw",
    encoder.encode("correct-horse-2026"),
    "PBKDF2",
    false,
    ["deriveKey"]
  );
  const saltBytes = Uint8Array.from(atob(exportedAfterNull.salt_b64), (c) =>
    c.charCodeAt(0)
  );
  const ivBytes = Uint8Array.from(atob(exportedAfterNull.iv_b64), (c) =>
    c.charCodeAt(0)
  );
  const cipherBytes = Uint8Array.from(
    atob(exportedAfterNull.ciphertext_b64),
    (c) => c.charCodeAt(0)
  );
  const aesKey = await crypto.subtle.deriveKey(
    {
      name: "PBKDF2",
      hash: "SHA-256",
      salt: saltBytes,
      iterations: exportedAfterNull.iterations,
    },
    baseKey,
    { name: "AES-GCM", length: 256 },
    false,
    ["decrypt"]
  );
  const plainBuf = await crypto.subtle.decrypt(
    { name: "AES-GCM", iv: ivBytes, tagLength: 128 },
    aesKey,
    cipherBytes
  );
  const decodedInner = JSON.parse(new TextDecoder().decode(plainBuf)) as {
    benefit_deeming: boolean | null;
  };
  assert.equal(decodedInner.benefit_deeming, null);
  assert.ok(feeWaiver.form_id === "or-ojd-fee-waiver");
  wipeVaultMemory();
});

test("PDF packet generation preserves WinAnsi Latin-1 accents, aligns Prepared (PT)/(MT), and removes OOTS jargon", async () => {
  const accented = "José García-Peña, niño, ¿qué?, ¡hola!";
  assert.equal(winAnsiSafe(accented), accented);
  assert.equal(winAnsiSafe("Test\u00ADsoft\u00A0space"), "Testsoft space");

  const utDate = formatPreparedDateForJurisdiction(
    "us-ut",
    new Date("2027-01-01T07:30:00Z")
  );
  assert.deepEqual(utDate, { dateIso: "2027-01-01", tzLabel: "MT" });

  const orDate = formatPreparedDateForJurisdiction(
    "us-or",
    new Date("2027-01-01T07:30:00Z")
  );
  assert.deepEqual(orDate, { dateIso: "2026-12-31", tzLabel: "PT" });

  const formsDir = path.resolve(process.cwd(), "registry/forms");
  const utNotice = parseYaml(
    fs.readFileSync(path.join(formsDir, "ut-tenant-57-17-5-deposit-notice.yaml"), "utf8")
  ) as FormDefinition;
  const facts = new Map<string, string>([
    ["tenant_full_name", "José García-Peña"],
    ["former_rental_address", "123 S Main St"],
    ["landlord_or_manager_name", "Oak Property LLC"],
    ["possession_surrender_date", "2026-10-01"],
    ["deposit_amount_paid", "1200"],
    ["forwarding_mailing_address", "PO Box 42, Salt Lake City, UT"],
  ]);
  const preview = evaluateFormDisclosure(utNotice, false, facts);
  const pdfBytes = await generatePacketPdfBytes(
    utNotice,
    preview,
    false,
    new Date("2027-01-01T07:30:00Z")
  );
  assert.equal(Buffer.from(pdfBytes.subarray(0, 5)).toString("latin1"), "%PDF-");
  const loadedPdf = await PDFDocument.load(pdfBytes);
  assert.equal(
    loadedPdf.getForm().getTextField("tenant_full_name").getText(),
    "José García-Peña"
  );
  const pdfLatin1 = Buffer.from(pdfBytes).toString("latin1");
  assert.ok(!pdfLatin1.includes("OOTS MINIMAL DISCLOSURE"));
});
