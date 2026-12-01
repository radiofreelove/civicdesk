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
  StructuredFee,
  TriageQuestion,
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

export function isQuestionVisible(
  question: TriageQuestion,
  answers: Record<string, unknown>
): boolean {
  if (!question.show_if) return true;
  return Boolean(jsonLogic.apply(question.show_if, answers));
}

export function resolveWorkflowInheritance(
  workflow: RuleWorkflow,
  allWorkflows: Map<string, RuleWorkflow>,
  visited = new Set<string>()
): RuleWorkflow {
  const localSeen = new Set<string>();
  for (const c of workflow.criteria) {
    if (localSeen.has(c.id)) {
      throw new Error(
        `Duplicate criterion id "${c.id}" in workflow "${workflow.workflow_id}"`
      );
    }
    localSeen.add(c.id);
  }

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
  const parentIds = new Set(parent.criteria.map((c) => c.id));

  const replacedIds = new Set<string>();
  for (const c of workflow.criteria) {
    replacedIds.add(c.id);
    if (c.replaces) {
      if (!parentIds.has(c.replaces)) {
        throw new Error(
          `Workflow "${workflow.workflow_id}" criterion "${c.id}" replaces unknown parent criterion "${c.replaces}"`
        );
      }
      replacedIds.add(c.replaces);
    }
  }

  const mergedCriteria: RuleCriterion[] = [
    ...parent.criteria.filter((c) => !replacedIds.has(c.id)),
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
      step_decision_modes: [],
      primary_decision_mode: "rule_bound",
      clocks: [],
      proof_required: [],
      proof_choice_groups: [],
      oververification_warnings: [],
      rule_guardrails: [],
      fees: [],
      unlocked_bridges: [],
      unlocked_bridge_ids: [],
      potential_bridges: [],
      potential_bridge_ids: [],
    };
  }

  const matched = workflow.criteria
    .filter(
      (criterion) =>
        isEffectiveOn(
          criterion.effective_from ?? workflow.effective_from,
          criterion.effective_to !== undefined
            ? criterion.effective_to
            : workflow.effective_to,
          asOf
        ) && Boolean(jsonLogic.apply(criterion.when, inputs))
    )
    .sort((a, b) => a.action_step.order - b.action_step.order);

  const modesSet = new Set<DecisionMode>();
  const stepDecisionModes: DecisionMode[] = [];
  const clocks: RuleClock[] = [];
  const proofChoiceGroupKeys = new Set<string>();
  const proofChoiceGroups: ProofChip[][] = [];
  const choiceMemberIds = new Set<string>();
  const proofRequiredMap = new Map<string, ProofChip>();
  const overWarnings: string[] = [];
  const ruleGuardrails: string[] = [];
  const fees: StructuredFee[] = [];
  const unlockedIdsSet = new Set<string>();
  const potentialIdsSet = new Set<string>();

  for (const c of matched) {
    modesSet.add(c.decision_mode);
    stepDecisionModes.push(c.decision_mode);

    if (c.clocks) {
      for (const clk of c.clocks) clocks.push(clk);
    }

    const anyOf = c.verification.proof_any_of ?? [];
    if (anyOf.length > 0) {
      const key = [...anyOf]
        .map((p) => p.id)
        .sort()
        .join("|");
      if (!proofChoiceGroupKeys.has(key)) {
        proofChoiceGroupKeys.add(key);
        proofChoiceGroups.push(anyOf);
      }
      for (const chip of anyOf) {
        choiceMemberIds.add(chip.id);
      }
    }

    for (const reqChip of c.verification.proof_required) {
      if (!proofRequiredMap.has(reqChip.id)) {
        proofRequiredMap.set(reqChip.id, reqChip);
      }
    }

    if (
      c.verification.common_oververification &&
      !overWarnings.includes(c.verification.common_oververification)
    ) {
      overWarnings.push(c.verification.common_oververification);
    }

    if (
      c.verification.rule_guardrail &&
      !ruleGuardrails.includes(c.verification.rule_guardrail)
    ) {
      ruleGuardrails.push(c.verification.rule_guardrail);
    }

    if (c.action_step.fee) {
      fees.push(c.action_step.fee);
    }

    if (c.unlocks_bridges) {
      for (const entry of c.unlocks_bridges) {
        const bId = typeof entry === "string" ? entry : entry.bridge_id;
        const condOk =
          typeof entry === "string" || !entry.unlock_if
            ? true
            : Boolean(jsonLogic.apply(entry.unlock_if, inputs));
        const b = bridges.get(bId);
        if (b && isEffectiveOn(b.effective_from, b.effective_to, asOf)) {
          if (condOk) {
            unlockedIdsSet.add(bId);
            potentialIdsSet.delete(bId);
          } else if (!unlockedIdsSet.has(bId)) {
            potentialIdsSet.add(bId);
          }
        }
      }
    }
  }

  // Remove any standalone required chip whose id is already part of an any-of group
  const dedupedRequired = Array.from(proofRequiredMap.values()).filter(
    (chip) => !choiceMemberIds.has(chip.id)
  );

  // Sort clocks by days ascending so earliest statutory deadlines always appear first
  const sortedClocks = [...clocks].sort((a, b) => a.days - b.days);

  const decisionModes = Array.from(modesSet);
  const primaryMode =
    MODE_PRIORITY.find((m) => modesSet.has(m)) ?? "rule_bound";

  const unlockedBridges = Array.from(unlockedIdsSet)
    .map((id) => bridges.get(id))
    .filter((b): b is LegalBridge => Boolean(b))
    .sort((a, b) => a.display_order - b.display_order);

  const potentialBridges = Array.from(potentialIdsSet)
    .map((id) => bridges.get(id))
    .filter((b): b is LegalBridge => Boolean(b))
    .sort((a, b) => a.display_order - b.display_order);

  return {
    workflow_id: workflow.workflow_id,
    as_of: asOf,
    safety_sensitive: workflow.safety_sensitive,
    matched_criteria: matched,
    matched_criteria_ids: matched.map((c) => c.id),
    decision_modes: decisionModes,
    step_decision_modes: stepDecisionModes,
    primary_decision_mode: primaryMode,
    clocks: sortedClocks,
    proof_required: dedupedRequired,
    proof_choice_groups: proofChoiceGroups,
    oververification_warnings: overWarnings,
    rule_guardrails: ruleGuardrails,
    fees,
    unlocked_bridges: unlockedBridges,
    unlocked_bridge_ids: unlockedBridges.map((b) => b.bridge_id),
    potential_bridges: potentialBridges,
    potential_bridge_ids: potentialBridges.map((b) => b.bridge_id),
  };
}

export interface ReachableLeaf {
  pathSegments: string[];
  answers: Record<string, string>;
  optionLabels: string[];
  evaluation: EvaluationResult;
}

export function enumerateReachableLeaves(
  workflow: RuleWorkflow,
  asOf: string,
  bridges: Map<string, LegalBridge>
): ReachableLeaf[] {
  const questions = workflow.triage_questions;
  const leaves: ReachableLeaf[] = [];

  function walk(
    qIdx: number,
    pathSegments: string[],
    answers: Record<string, string>,
    optionLabels: string[]
  ): void {
    let nextIdx = qIdx;
    while (
      nextIdx < questions.length &&
      !isQuestionVisible(questions[nextIdx], answers)
    ) {
      nextIdx++;
    }
    if (nextIdx >= questions.length) {
      leaves.push({
        pathSegments,
        answers,
        optionLabels,
        evaluation: evaluateWorkflow(workflow, answers, asOf, bridges),
      });
      return;
    }
    const q = questions[nextIdx];
    for (const opt of q.options) {
      walk(
        nextIdx + 1,
        [...pathSegments, opt.value],
        { ...answers, [q.id]: opt.value },
        [...optionLabels, opt.label]
      );
    }
  }

  walk(0, [], {}, []);
  return leaves;
}

export function findUnlockedBridgesByProofs(
  heldProofs: string[],
  bridges: LegalBridge[],
  asOf: string
): LegalBridge[] {
  const heldSet = new Set(heldProofs.map((p) => p.toLowerCase()));
  return bridges
    .filter(
      (b) =>
        isEffectiveOn(b.effective_from, b.effective_to, asOf) &&
        b.from_proofs.some((p) => heldSet.has(p.toLowerCase()))
    )
    .sort((a, b) => a.display_order - b.display_order);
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

    if (tc.expect.step_decision_modes) {
      if (
        JSON.stringify(res.step_decision_modes) !==
        JSON.stringify(tc.expect.step_decision_modes)
      ) {
        failures.push({
          suite_id: suite.suite_id,
          case_id: tc.id,
          reason: `step_decision_modes mismatch: expected ${JSON.stringify(tc.expect.step_decision_modes)}, got ${JSON.stringify(res.step_decision_modes)}`,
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

    if (tc.expect.must_not_unlock_bridge_ids) {
      for (const forbiddenId of tc.expect.must_not_unlock_bridge_ids) {
        if (res.unlocked_bridge_ids.includes(forbiddenId)) {
          failures.push({
            suite_id: suite.suite_id,
            case_id: tc.id,
            reason: `must_not_unlock_bridge_ids violated: "${forbiddenId}" was unlocked`,
          });
        }
      }
    }

    if (tc.expect.clock_days) {
      const actualClockDays = res.clocks.map((c) => c.days);
      if (
        JSON.stringify(actualClockDays) !== JSON.stringify(tc.expect.clock_days)
      ) {
        failures.push({
          suite_id: suite.suite_id,
          case_id: tc.id,
          reason: `clock_days mismatch: expected ${JSON.stringify(tc.expect.clock_days)}, got ${JSON.stringify(actualClockDays)}`,
        });
      }
    }

    if (tc.expect.required_proof_ids) {
      const actualReq = res.proof_required.map((p) => p.id).sort();
      const expectedReq = [...tc.expect.required_proof_ids].sort();
      if (JSON.stringify(actualReq) !== JSON.stringify(expectedReq)) {
        failures.push({
          suite_id: suite.suite_id,
          case_id: tc.id,
          reason: `required_proof_ids mismatch: expected ${JSON.stringify(expectedReq)}, got ${JSON.stringify(actualReq)}`,
        });
      }
    }

    if (tc.expect.any_of_proof_groups) {
      const actualGroups = res.proof_choice_groups
        .map((g) => g.map((p) => p.id).sort())
        .sort((a, b) => a.join("|").localeCompare(b.join("|")));
      const expectedGroups = tc.expect.any_of_proof_groups
        .map((g) => [...g].sort())
        .sort((a, b) => a.join("|").localeCompare(b.join("|")));
      if (JSON.stringify(actualGroups) !== JSON.stringify(expectedGroups)) {
        failures.push({
          suite_id: suite.suite_id,
          case_id: tc.id,
          reason: `any_of_proof_groups mismatch: expected ${JSON.stringify(expectedGroups)}, got ${JSON.stringify(actualGroups)}`,
        });
      }
    }

    if (tc.expect.fee_amounts_usd) {
      const actualFees = res.fees.map((f) => f.amount_usd);
      if (
        JSON.stringify(actualFees) !== JSON.stringify(tc.expect.fee_amounts_usd)
      ) {
        failures.push({
          suite_id: suite.suite_id,
          case_id: tc.id,
          reason: `fee_amounts_usd mismatch: expected ${JSON.stringify(tc.expect.fee_amounts_usd)}, got ${JSON.stringify(actualFees)}`,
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
