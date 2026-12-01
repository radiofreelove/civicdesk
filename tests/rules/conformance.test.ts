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
});
