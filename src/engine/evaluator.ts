import jsonLogic from "json-logic-js";
import type {
  ConformanceSuite,
  DecisionMode,
  EvaluationResult,
  LegalBridge,
  ProofChip,
  RuleClock,
  RuleCriterion,
  RuleWorkflow,
} from "./types.js";

const MODE_PRIORITY: DecisionMode[] = [
  "in_court",
  "judgment_bound",
  "local_varies",
  "rule_bound",
];

export function isEffectiveOn(
  effectiveFrom: string,
  effectiveTo: string | null,
  asOf: string
): boolean {
  if (asOf < effectiveFrom) return false;
  if (effectiveTo !== null && asOf > effectiveTo) return false;
  return true;
}

export function resolveWorkflowInheritance(
  workflow: RuleWorkflow,
  allWorkflows: Map<string, RuleWorkflow>,
  visited = new Set<string>()
): RuleWorkflow {
  if (!workflow.extends) {
    return workflow;
  }
  if (visited.has(workflow.workflow_id)) {
    throw new Error(`Circular extends chain detected at ${workflow.workflow_id}`);
  }
  visited.add(workflow.workflow_id);

  const parentRaw = allWorkflows.get(workflow.extends);
  if (!parentRaw) {
    throw new Error(
      `Workflow "${workflow.workflow_id}" extends missing workflow "${workflow.extends}"`
    );
  }
  const parent = resolveWorkflowInheritance(parentRaw, allWorkflows, visited);

  const childIds = new Set(workflow.criteria.map((c) => c.id));
  const mergedCriteria: RuleCriterion[] = [
    ...parent.criteria.filter((c) => !childIds.has(c.id)),
    ...workflow.criteria,
  ];

  return {
    ...workflow,
    notice_matcher: workflow.notice_matcher ?? parent.notice_matcher ?? null,
    criteria: mergedCriteria,
  };
}

export function evaluateWorkflow(
  workflow: RuleWorkflow,
  inputs: Record<string, unknown>,
  asOf: string,
  bridges: Map<string, LegalBridge>
): EvaluationResult {
  if (!isEffectiveOn(workflow.effective_from, workflow.effective_to, asOf)) {
    return {
      workflow_id: workflow.workflow_id,
      as_of: asOf,
      safety_sensitive: workflow.safety_sensitive,
      matched_criteria: [],
      matched_criteria_ids: [],
      decision_modes: [],
      primary_decision_mode: "rule_bound",
      clocks: [],
      proof_chips: [],
      proof_or_chips: [],
      proof_required: [],
      proof_choice_groups: [],
      oververification_warnings: [],
      unlocked_bridges: [],
      unlocked_bridge_ids: [],
    };
  }

  const matched = workflow.criteria
    .filter((criterion) => Boolean(jsonLogic.apply(criterion.when, inputs)))
    .sort((a, b) => a.action_step.order - b.action_step.order);

  const modesSet = new Set<DecisionMode>();
  const clocks: RuleClock[] = [];
  const proofMap = new Map<string, ProofChip>();
  const proofOrMap = new Map<string, ProofChip>();
  const proofRequiredMap = new Map<string, ProofChip>();
  const proofChoiceGroupKeys = new Set<string>();
  const proofChoiceGroups: ProofChip[][] = [];
  const overWarnings: string[] = [];
  const bridgeIdsSet = new Set<string>();

  for (const c of matched) {
    modesSet.add(c.decision_mode);
    if (c.clocks) {
      for (const clk of c.clocks) clocks.push(clk);
    }
    for (const chip of c.verification.proof_chips) {
      proofMap.set(chip.label.toLowerCase(), chip);
    }
    const orChips = c.verification.proof_or_chips ?? [];
    if (orChips.length > 0) {
      for (const chip of orChips) {
        proofOrMap.set(chip.label.toLowerCase(), chip);
      }
      if (c.verification.proof_chips.length > 1) {
        for (const reqChip of c.verification.proof_chips.slice(0, -1)) {
          proofRequiredMap.set(reqChip.label.toLowerCase(), reqChip);
        }
        const paired = [
          c.verification.proof_chips[c.verification.proof_chips.length - 1],
          ...orChips,
        ];
        const key = paired.map((p) => p.label.toLowerCase()).join("|");
        if (!proofChoiceGroupKeys.has(key)) {
          proofChoiceGroupKeys.add(key);
          proofChoiceGroups.push(paired);
        }
      } else {
        const paired = [...c.verification.proof_chips, ...orChips];
        const key = paired.map((p) => p.label.toLowerCase()).join("|");
        if (!proofChoiceGroupKeys.has(key)) {
          proofChoiceGroupKeys.add(key);
          proofChoiceGroups.push(paired);
        }
      }
    } else {
      for (const reqChip of c.verification.proof_chips) {
        proofRequiredMap.set(reqChip.label.toLowerCase(), reqChip);
      }
    }
    if (
      c.verification.common_oververification &&
      !overWarnings.includes(c.verification.common_oververification)
    ) {
      overWarnings.push(c.verification.common_oververification);
    }
    if (c.unlocks_bridges) {
      for (const bId of c.unlocks_bridges) {
        const b = bridges.get(bId);
        if (b && isEffectiveOn(b.effective_from, b.effective_to, asOf)) {
          bridgeIdsSet.add(bId);
        }
      }
    }
  }

  const decisionModes = Array.from(modesSet);
  const primaryMode =
    MODE_PRIORITY.find((m) => modesSet.has(m)) ?? "rule_bound";
  const unlockedBridgeIds = Array.from(bridgeIdsSet);
  const unlockedBridges = unlockedBridgeIds
    .map((id) => bridges.get(id))
    .filter((b): b is LegalBridge => Boolean(b));

  return {
    workflow_id: workflow.workflow_id,
    as_of: asOf,
    safety_sensitive: workflow.safety_sensitive,
    matched_criteria: matched,
    matched_criteria_ids: matched.map((c) => c.id),
    decision_modes: decisionModes,
    primary_decision_mode: primaryMode,
    clocks,
    proof_chips: Array.from(proofMap.values()),
    proof_or_chips: Array.from(proofOrMap.values()),
    proof_required: Array.from(proofRequiredMap.values()),
    proof_choice_groups: proofChoiceGroups,
    oververification_warnings: overWarnings,
    unlocked_bridges: unlockedBridges,
    unlocked_bridge_ids: unlockedBridgeIds,
  };
}

export function findUnlockedBridgesByProofs(
  heldProofs: string[],
  bridges: LegalBridge[],
  asOf: string
): LegalBridge[] {
  const heldSet = new Set(heldProofs.map((p) => p.toLowerCase()));
  return bridges.filter(
    (b) =>
      isEffectiveOn(b.effective_from, b.effective_to, asOf) &&
      b.from_proofs.some((p) => heldSet.has(p.toLowerCase()))
  );
}

export interface ConformanceFailure {
  suite_id: string;
  case_id: string;
  reason: string;
}

export function runConformanceSuite(
  suite: ConformanceSuite,
  resolvedWorkflows: Map<string, RuleWorkflow>,
  bridges: Map<string, LegalBridge>
): ConformanceFailure[] {
  const failures: ConformanceFailure[] = [];
  const workflow = resolvedWorkflows.get(suite.workflow_id);
  if (!workflow) {
    return [
      {
        suite_id: suite.suite_id,
        case_id: "*",
        reason: `Missing workflow "${suite.workflow_id}"`,
      },
    ];
  }

  for (const tc of suite.cases) {
    const res = evaluateWorkflow(workflow, tc.inputs, tc.as_of, bridges);

    const actualIds = [...res.matched_criteria_ids].sort();
    const expectedIds = [...tc.expect.matched_criteria_ids].sort();
    if (JSON.stringify(actualIds) !== JSON.stringify(expectedIds)) {
      failures.push({
        suite_id: suite.suite_id,
        case_id: tc.id,
        reason: `matched_criteria_ids mismatch: expected ${JSON.stringify(expectedIds)}, got ${JSON.stringify(actualIds)}`,
      });
    }

    if (tc.expect.decision_modes) {
      const actualModes = [...res.decision_modes].sort();
      const expectedModes = [...tc.expect.decision_modes].sort();
      if (JSON.stringify(actualModes) !== JSON.stringify(expectedModes)) {
        failures.push({
          suite_id: suite.suite_id,
          case_id: tc.id,
          reason: `decision_modes mismatch: expected ${JSON.stringify(expectedModes)}, got ${JSON.stringify(actualModes)}`,
        });
      }
    }

    if (tc.expect.unlocked_bridge_ids) {
      const actualBridges = [...res.unlocked_bridge_ids].sort();
      const expectedBridges = [...tc.expect.unlocked_bridge_ids].sort();
      if (JSON.stringify(actualBridges) !== JSON.stringify(expectedBridges)) {
        failures.push({
          suite_id: suite.suite_id,
          case_id: tc.id,
          reason: `unlocked_bridge_ids mismatch: expected ${JSON.stringify(expectedBridges)}, got ${JSON.stringify(actualBridges)}`,
        });
      }
    }

    if (
      typeof tc.expect.has_oververification_warning === "boolean" &&
      (res.oververification_warnings.length > 0) !==
        tc.expect.has_oververification_warning
    ) {
      failures.push({
        suite_id: suite.suite_id,
        case_id: tc.id,
        reason: `has_oververification_warning mismatch: expected ${tc.expect.has_oververification_warning}`,
      });
    }

    if (
      typeof tc.expect.safety_sensitive === "boolean" &&
      res.safety_sensitive !== tc.expect.safety_sensitive
    ) {
      failures.push({
        suite_id: suite.suite_id,
        case_id: tc.id,
        reason: `safety_sensitive mismatch: expected ${tc.expect.safety_sensitive}, got ${res.safety_sensitive}`,
      });
    }
  }

  return failures;
}
