import path from "node:path";
import { describe, expect, it } from "vitest";
import { loadAndValidateRegistry } from "../../src/compiler/registry.js";
import {
  evaluateWorkflow,
  findUnlockedBridgesByProofs,
  isEffectiveOn,
  runConformanceSuite,
} from "../../src/engine/evaluator.js";

const ROOT = path.resolve(process.cwd());

describe("Searchlight 4-Pillar Registry & Executable Conformance Suites", () => {
  const reg = loadAndValidateRegistry(ROOT);

  it("loads valid facts, concepts, bridges, workflows, and suites", () => {
    expect(reg.facts.size).toBeGreaterThanOrEqual(5);
    expect(reg.concepts.size).toBeGreaterThanOrEqual(2);
    expect(reg.bridges.size).toBeGreaterThanOrEqual(6);
    expect(reg.resolvedWorkflows.size).toBeGreaterThanOrEqual(5);
    expect(reg.suites.length).toBeGreaterThanOrEqual(4);
  });

  it("resolves layer-cake extends: inheritance from federal floor into Oregon benefits", () => {
    const orBenefits = reg.resolvedWorkflows.get("us-or-benefits-core");
    expect(orBenefits).toBeDefined();
    const ids = orBenefits!.criteria.map((c) => c.id);
    expect(ids).toContain("fed_ex_parte_data_first");
    expect(ids).toContain("fed_fair_hearing_aid_pending");
    expect(ids).toContain("or_one_renewal_channel");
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

  it("enforces temporal effective_from / effective_to bounds", () => {
    expect(isEffectiveOn("2026-01-01", null, "2026-11-30")).toBe(true);
    expect(isEffectiveOn("2026-01-01", "2026-06-01", "2026-11-30")).toBe(false);
    expect(isEffectiveOn("2027-01-01", null, "2026-11-30")).toBe(false);

    const wf = reg.resolvedWorkflows.get("us-or-renters-core")!;
    const beforeEffective = evaluateWorkflow(
      wf,
      { renter_issue: "eviction_notice", has_benefit_letter: "yes" },
      "2025-01-01",
      reg.bridges
    );
    expect(beforeEffective.matched_criteria_ids).toEqual([]);
  });

  it("computes Rung 5 & 6 Keystone bridges from held benefit proofs", () => {
    const unlocked = findUnlockedBridgesByProofs(
      ["snap"],
      Array.from(reg.bridges.values()),
      "2026-11-30"
    );
    const ids = unlocked.map((b) => b.bridge_id);
    expect(ids).toContain("fed-wic-adjunct");
    expect(ids).toContain("fed-hud-hotma-safe-harbor");
    expect(ids).toContain("or-court-fee-waiver");
    expect(ids).toContain("fed-school-meals-summer-ebt");
  });
});
