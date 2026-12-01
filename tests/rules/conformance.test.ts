import path from "node:path";
import { describe, expect, it } from "vitest";
import {
  OVERVERIFICATION_DEMAND_RE,
  assertQuestionProtocol,
  loadAndValidateRegistry,
} from "../../src/compiler/registry.js";
import {
  evaluateWorkflow,
  findUnlockedBridgesByProofs,
  isEffectiveOn,
  resolveWorkflowInheritance,
  runConformanceSuite,
} from "../../src/engine/evaluator.js";
import type { RuleWorkflow } from "../../src/engine/types.js";
import { buildFaviconIco, encodeQrVersion2M } from "../../src/ui/icons.js";

const ROOT = path.resolve(process.cwd());

describe("Searchlight 4-Pillar Registry & Executable Conformance Suites", () => {
  const reg = loadAndValidateRegistry(ROOT);

  it("loads valid facts, concepts, bridges, workflows, and >=30 conformance cases", () => {
    expect(reg.facts.size).toBeGreaterThanOrEqual(6);
    expect(reg.concepts.size).toBeGreaterThanOrEqual(2);
    expect(reg.concepts.get("income")?.programs.length).toBeGreaterThanOrEqual(5);
    expect(reg.bridges.size).toBe(7);
    expect(reg.resolvedWorkflows.size).toBe(5);
    expect(reg.suites.length).toBe(4);
    const totalCases = reg.suites.reduce((sum, s) => sum + s.cases.length, 0);
    expect(totalCases).toBeGreaterThanOrEqual(30);
  });

  it("resolves layer-cake extends: and replaces: inheritance cleanly", () => {
    const orBenefits = reg.resolvedWorkflows.get("us-or-benefits-core");
    expect(orBenefits).toBeDefined();
    const ids = orBenefits!.criteria.map((c) => c.id);
    expect(ids).toContain("fed_ex_parte_data_first");
    expect(ids).toContain("or_oha_hearing_route");
    expect(ids).not.toContain("fed_fair_hearing_aid_pending");
    expect(ids).toContain("or_one_renewal_channel");

    // Invalid replaces target throws at compile time
    const badChild: RuleWorkflow = {
      ...reg.rawWorkflows.get("us-or-benefits-core")!,
      workflow_id: "bad-child",
      criteria: [
        {
          ...orBenefits!.criteria[0],
          id: "bad_override",
          replaces: "non_existent_parent_criterion",
        },
      ],
    };
    const tempMap = new Map(reg.rawWorkflows);
    tempMap.set("bad-child", badChild);
    expect(() => resolveWorkflowInheritance(badChild, tempMap)).toThrow(
      /replaces unknown parent criterion/i
    );
  });

  it("passes 100% of executable conformance scenarios", () => {
    for (const suite of reg.suites) {
      const failures = runConformanceSuite(
        suite,
        reg.resolvedWorkflows,
        reg.bridges
      );
      expect(failures, JSON.stringify(failures, null, 2)).toEqual([]);
    }
  });

  it("enforces workflow and criterion-level temporal effective_from / effective_to bounds", () => {
    expect(isEffectiveOn("2026-01-01", null, "2026-11-30")).toBe(true);
    expect(isEffectiveOn("2026-01-01", "2026-06-01", "2026-11-30")).toBe(false);
    expect(isEffectiveOn("2027-01-01", null, "2026-11-30")).toBe(false);

    const renters = reg.resolvedWorkflows.get("us-or-renters-core")!;
    const beforeEffective = evaluateWorkflow(
      renters,
      { renter_issue: "eviction_notice", has_benefit_letter: "yes" },
      "2025-01-01",
      reg.bridges
    );
    expect(beforeEffective.matched_criteria_ids).toEqual([]);

    const cap2026 = evaluateWorkflow(
      renters,
      { renter_issue: "rent_increase" },
      "2026-12-31",
      reg.bridges
    );
    expect(cap2026.matched_criteria_ids).toEqual(["or_rent_increase_cap_2026"]);

    const cap2027 = evaluateWorkflow(
      renters,
      { renter_issue: "rent_increase" },
      "2027-01-01",
      reg.bridges
    );
    expect(cap2027.matched_criteria_ids).toEqual(["or_rent_increase_cap_2027"]);

    const benefits = reg.resolvedWorkflows.get("us-or-benefits-core")!;
    const preRule = evaluateWorkflow(
      benefits,
      { need: "renewal", medicaid_group: "expansion_19_64" },
      "2026-07-01",
      reg.bridges
    );
    expect(preRule.matched_criteria_ids).not.toContain(
      "fed_2027_community_engagement_litigation"
    );
  });

  it("gates conditional bridge unlocks on unlock_if and preserves potential bridges", () => {
    const renters = reg.resolvedWorkflows.get("us-or-renters-core")!;
    const withoutLetter = evaluateWorkflow(
      renters,
      { renter_issue: "eviction_notice", has_benefit_letter: "no" },
      "2026-11-30",
      reg.bridges
    );
    expect(withoutLetter.unlocked_bridge_ids).toEqual([]);
    expect(withoutLetter.potential_bridge_ids).toEqual(["or-court-fee-waiver"]);

    const withLetter = evaluateWorkflow(
      renters,
      { renter_issue: "eviction_notice", has_benefit_letter: "yes" },
      "2026-11-30",
      reg.bridges
    );
    expect(withLetter.unlocked_bridge_ids).toEqual(["or-court-fee-waiver"]);
    expect(withLetter.potential_bridge_ids).toEqual([]);
  });

  it("computes Rung 5 & 6 Keystone bridges in deterministic display_order", () => {
    const snapUnlocked = findUnlockedBridgesByProofs(
      ["snap"],
      Array.from(reg.bridges.values()),
      "2026-11-30"
    );
    const snapIds = snapUnlocked.map((b) => b.bridge_id);
    expect(snapIds).toEqual([
      "fed-wic-adjunct",
      "or-court-fee-waiver",
      "fed-school-meals-summer-ebt",
      "fed-hud-hotma-safe-harbor",
    ]);

    const mspUnlocked = findUnlockedBridgesByProofs(
      ["msp"],
      Array.from(reg.bridges.values()),
      "2026-11-30"
    );
    expect(mspUnlocked.map((b) => b.bridge_id)).toEqual([
      "fed-msp-part-d-lis",
    ]);

    const liheapUnlocked = findUnlockedBridgesByProofs(
      ["liheap"],
      Array.from(reg.bridges.values()),
      "2026-11-30"
    );
    expect(liheapUnlocked.map((b) => b.bridge_id)).toEqual([
      "fed-renter-weatherization",
    ]);
  });

  it("enforces Question Protocol (rejecting redundant/duplicate sibling leaves) and oververification demand lint", () => {
    const renters = reg.resolvedWorkflows.get("us-or-renters-core")!;
    const redundantWorkflow: RuleWorkflow = {
      ...renters,
      workflow_id: "redundant-test",
      triage_questions: [
        {
          id: "dummy_q",
          prompt: "Does this question change anything?",
          options: [
            { value: "a", label: "Option A", icon: "check" },
            { value: "b", label: "Option B", icon: "shield" },
          ],
        },
      ],
      criteria: [
        {
          ...renters.criteria[0],
          when: { in: [{ var: "dummy_q" }, ["a", "b"]] },
        },
      ],
    };
    expect(() =>
      assertQuestionProtocol(redundantWorkflow, reg.bridges, "2026-11-30")
    ).toThrow(/Question Protocol violation/i);

    expect(
      OVERVERIFICATION_DEMAND_RE.test(
        "Buildings built less than 15 years ago are exempt from the cap."
      )
    ).toBe(false);
    expect(
      OVERVERIFICATION_DEMAND_RE.test(
        "Agencies cannot demand extra pay stubs when electronic data already matches."
      )
    ).toBe(true);
  });

  it("generates a valid 32x32 PNG-in-ICO favicon and a decodable ISO/IEC 18004 QR Version 2-M matrix", () => {
    const ico = buildFaviconIco();
    expect(ico.readUInt16LE(0)).toBe(0);
    expect(ico.readUInt16LE(2)).toBe(1);
    expect(ico.readUInt16LE(4)).toBe(1);
    expect(ico[6]).toBe(32);
    expect(ico[7]).toBe(32);
    // Embedded PNG signature starts at offset 22
    expect(ico.subarray(22, 30)).toEqual(
      Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a])
    );

    const payload = "https://civicdesk.net";
    const grid = encodeQrVersion2M(payload);
    const size = 25;
    expect(grid.length).toBe(size);
    expect(grid.every((row) => row.length === size)).toBe(true);
    // Dark module (17, 8) and center of alignment pattern (18, 18)
    expect(grid[17][8]).toBe(true);
    expect(grid[18][18]).toBe(true);

    // Read both format copies and verify identical + valid BCH(15,5)
    const tlCoords: Array<[number, number]> = [
      [8, 0], [8, 1], [8, 2], [8, 3], [8, 4], [8, 5], [8, 7], [8, 8],
      [7, 8], [5, 8], [4, 8], [3, 8], [2, 8], [1, 8], [0, 8],
    ];
    let fmt1 = 0;
    for (const [r, c] of tlCoords) fmt1 = (fmt1 << 1) | (grid[r][c] ? 1 : 0);
    let fmt2 = 0;
    for (let i = 0; i < 7; i++) fmt2 = (fmt2 << 1) | (grid[size - 1 - i][8] ? 1 : 0);
    for (let i = 0; i < 8; i++) fmt2 = (fmt2 << 1) | (grid[8][size - 8 + i] ? 1 : 0);
    expect(fmt1).toBe(fmt2);

    const unmaskedFmt = fmt1 ^ 0x5412;
    let bchRem = unmaskedFmt;
    for (let bit = 14; bit >= 10; bit--) {
      if ((bchRem >> bit) & 1) bchRem ^= 0x537 << (bit - 10);
    }
    expect(bchRem).toBe(0);
    const eccBits = (unmaskedFmt >> 13) & 0x3;
    const mask = (unmaskedFmt >> 10) & 0x7;
    expect(eccBits).toBe(0b00); // Level M

    // Independently unmask and read all 44 codewords (28 data + 16 EC)
    const isFunc = (r: number, c: number): boolean => {
      if (r <= 8 && c <= 8) return true;
      if (r <= 8 && c >= size - 8) return true;
      if (r >= size - 8 && c <= 8) return true;
      if (r === 6 || c === 6) return true;
      if (r >= 16 && r <= 20 && c >= 16 && c <= 20) return true;
      return false;
    };
    const evalMask = (m: number, r: number, c: number): boolean => {
      switch (m) {
        case 0: return (r + c) % 2 === 0;
        case 1: return r % 2 === 0;
        case 2: return c % 3 === 0;
        case 3: return (r + c) % 3 === 0;
        case 4: return (Math.floor(r / 2) + Math.floor(c / 3)) % 2 === 0;
        case 5: return ((r * c) % 2) + ((r * c) % 3) === 0;
        case 6: return (((r * c) % 2) + ((r * c) % 3)) % 2 === 0;
        default: return (((r + c) % 2) + ((r * c) % 3)) % 2 === 0;
      }
    };

    const rawBits: number[] = [];
    let upward = true;
    for (let col = size - 1; col >= 1; col -= 2) {
      if (col === 6) col--;
      for (let step = 0; step < size; step++) {
        const r = upward ? size - 1 - step : step;
        for (const c of [col, col - 1]) {
          if (!isFunc(r, c)) {
            const bit = grid[r][c] !== evalMask(mask, r, c) ? 1 : 0;
            rawBits.push(bit);
          }
        }
      }
      upward = !upward;
    }
    expect(rawBits.length).toBe(44 * 8 + 7);

    const codewords: number[] = [];
    for (let i = 0; i < 44; i++) {
      let cw = 0;
      for (let b = 0; b < 8; b++) cw = (cw << 1) | rawBits[i * 8 + b];
      codewords.push(cw);
    }

    // Verify all 16 Reed-Solomon syndromes evaluate to 0 in GF(256) (poly 0x11D)
    const gfMul = (a: number, b: number) => {
      let res = 0, aa = a, bb = b;
      while (bb > 0) {
        if (bb & 1) res ^= aa;
        aa <<= 1;
        if (aa & 0x100) aa ^= 0x11d;
        bb >>= 1;
      }
      return res;
    };
    let root = 1;
    for (let s = 0; s < 16; s++) {
      let acc = 0;
      for (const cw of codewords) acc = gfMul(acc, root) ^ cw;
      expect(acc).toBe(0);
      root = gfMul(root, 2);
    }

    // Decode Byte-mode payload directly from first 28 data codewords
    const mode = (codewords[0] >> 4) & 0xf;
    expect(mode).toBe(0b0100);
    const len = ((codewords[0] & 0xf) << 4) | ((codewords[1] >> 4) & 0xf);
    expect(len).toBe(payload.length);
    const decodedBytes: number[] = [];
    for (let i = 0; i < len; i++) {
      const hi = codewords[1 + i] & 0xf;
      const lo = (codewords[2 + i] >> 4) & 0xf;
      decodedBytes.push((hi << 4) | lo);
    }
    expect(Buffer.from(decodedBytes).toString("utf8")).toBe(payload);
  });
});
