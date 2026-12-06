import '../models/bridge.dart';
import '../models/conformance.dart';
import '../models/enums.dart';
import '../models/evaluation.dart';
import '../models/rule.dart';
import 'json_logic.dart';

/// Checks whether a date [asOf] (`YYYY-MM-DD`) falls within
/// `[effectiveFrom, effectiveTo]` inclusive.
bool isEffectiveOn(String effectiveFrom, String? effectiveTo, String asOf) {
  if (asOf.compareTo(effectiveFrom) < 0) return false;
  if (effectiveTo != null && asOf.compareTo(effectiveTo) > 0) return false;
  return true;
}

/// Evaluates conditional `show_if` visibility for a [TriageQuestion].
bool isQuestionVisible(TriageQuestion question, Map<String, Object?> answers) {
  final showIf = question.showIf;
  if (showIf == null) return true;
  return JsonLogic.applyBool(showIf, answers);
}

/// Resolves `extends:` and `replaces:` layer-cake inheritance for [workflow].
RuleWorkflow resolveWorkflowInheritance(
  RuleWorkflow workflow,
  Map<String, RuleWorkflow> allWorkflows, [
  Set<String>? visited,
]) {
  final seen = visited ?? <String>{};
  final localSeen = <String>{};
  for (final c in workflow.criteria) {
    if (!localSeen.add(c.id)) {
      throw StateError(
        'Duplicate criterion id "${c.id}" in workflow "${workflow.workflowId}"',
      );
    }
  }

  final parentId = workflow.extendsWorkflowId;
  if (parentId == null) {
    return workflow;
  }
  if (!seen.add(workflow.workflowId)) {
    throw StateError(
      'Circular extends chain detected at ${workflow.workflowId}',
    );
  }

  final parentRaw = allWorkflows[parentId];
  if (parentRaw == null) {
    throw StateError(
      'Workflow "${workflow.workflowId}" extends missing workflow "$parentId"',
    );
  }
  final parent = resolveWorkflowInheritance(parentRaw, allWorkflows, seen);
  final parentIds = {for (final c in parent.criteria) c.id};

  final replacedIds = <String>{};
  for (final c in workflow.criteria) {
    replacedIds.add(c.id);
    final replaces = c.replaces;
    if (replaces != null) {
      if (!parentIds.contains(replaces)) {
        throw StateError(
          'Workflow "${workflow.workflowId}" criterion "${c.id}" replaces unknown parent criterion "$replaces"',
        );
      }
      replacedIds.add(replaces);
    }
  }

  final overridesById = <String, CriterionOverride>{
    for (final ov in workflow.criterionOverrides ?? const <CriterionOverride>[])
      ov.id: ov,
  };
  for (final ovId in overridesById.keys) {
    if (!parentIds.contains(ovId)) {
      throw StateError(
        'Workflow "${workflow.workflowId}" criterion_overrides targets unknown parent criterion "$ovId"',
      );
    }
  }

  final mergedCriteria = <RuleCriterion>[
    for (final c in parent.criteria)
      if (!replacedIds.contains(c.id))
        overridesById.containsKey(c.id)
            ? c.applyOverride(overridesById[c.id]!)
            : c,
    ...workflow.criteria,
  ];

  final mergedQuestions = workflow.triageQuestions.isEmpty
      ? parent.triageQuestions
      : workflow.triageQuestions;

  return workflow.copyWith(
    noticeMatcher: workflow.noticeMatcher ?? parent.noticeMatcher,
    triageQuestions: mergedQuestions,
    criteria: mergedCriteria,
  );
}

/// Evaluates [workflow] for [inputs] on date [asOf] against [bridges].
EvaluationResult evaluateWorkflow(
  RuleWorkflow workflow,
  Map<String, Object?> inputs,
  String asOf,
  Map<String, LegalBridge> bridges,
) {
  if (!isEffectiveOn(workflow.effectiveFrom, workflow.effectiveTo, asOf)) {
    return EvaluationResult(
      workflowId: workflow.workflowId,
      asOf: asOf,
      safetySensitive: workflow.safetySensitive,
      matchedCriteria: const [],
      matchedCriteriaIds: const [],
      decisionModes: const [],
      stepDecisionModes: const [],
      primaryDecisionMode: DecisionMode.ruleBound,
      clocks: const [],
      proofRequired: const [],
      proofChoiceGroups: const [],
      oververificationWarnings: const [],
      ruleGuardrails: const [],
      fees: const [],
      unlockedBridges: const [],
      unlockedBridgeIds: const [],
      potentialBridges: const [],
      potentialBridgeIds: const [],
      hasConfirmedBenefitLetter: false,
    );
  }

  final matched = workflow.criteria.where((criterion) {
    final effFrom = criterion.effectiveFrom ?? workflow.effectiveFrom;
    final effTo = criterion.hasExplicitEffectiveTo
        ? criterion.effectiveTo
        : workflow.effectiveTo;
    return isEffectiveOn(effFrom, effTo, asOf) &&
        JsonLogic.applyBool(criterion.when, inputs);
  }).toList()..sort((a, b) => a.actionStep.order.compareTo(b.actionStep.order));

  final modesSet = <DecisionMode>{};
  final stepDecisionModes = <DecisionMode>[];
  final clocks = <RuleClock>[];
  final proofChoiceGroupKeys = <String>{};
  final proofChoiceGroups = <List<ProofChip>>[];
  final choiceMemberIds = <String>{};
  final proofRequiredMap = <String, ProofChip>{};
  final overWarnings = <String>[];
  final ruleGuardrails = <String>[];
  final fees = <StructuredFee>[];
  final unlockedIdsSet = <String>{};
  final potentialIdsSet = <String>{};

  for (final c in matched) {
    modesSet.add(c.decisionMode);
    stepDecisionModes.add(c.decisionMode);

    if (c.clocks case final cClocks?) {
      clocks.addAll(cClocks);
    }

    final anyOf = c.verification.proofAnyOf ?? const <ProofChip>[];
    if (anyOf.isNotEmpty) {
      final sortedIds = [for (final p in anyOf) p.id]..sort();
      final key = sortedIds.join('|');
      if (proofChoiceGroupKeys.add(key)) {
        proofChoiceGroups.add(anyOf);
      }
      for (final chip in anyOf) {
        choiceMemberIds.add(chip.id);
      }
    }

    for (final reqChip in c.verification.proofRequired) {
      proofRequiredMap.putIfAbsent(reqChip.id, () => reqChip);
    }

    final over = c.verification.commonOververification;
    if (over != null && !overWarnings.contains(over)) {
      overWarnings.add(over);
    }

    final guard = c.verification.ruleGuardrail;
    if (guard != null && !ruleGuardrails.contains(guard)) {
      ruleGuardrails.add(guard);
    }

    if (c.actionStep.fee case final fee?) {
      fees.add(fee);
    }

    if (c.unlocksBridges case final unlocks?) {
      for (final entry in unlocks) {
        final condOk = switch (entry) {
          UnconditionalBridgeUnlock() => true,
          ConditionalBridgeUnlock(:final unlockIf) =>
            unlockIf == null ? true : JsonLogic.applyBool(unlockIf, inputs),
        };
        final bridge = bridges[entry.bridgeId];
        if (bridge != null &&
            bridge.isEnabledForJurisdiction(workflow.jurisdiction) &&
            isEffectiveOn(bridge.effectiveFrom, bridge.effectiveTo, asOf)) {
          if (condOk) {
            unlockedIdsSet.add(entry.bridgeId);
            potentialIdsSet.remove(entry.bridgeId);
          } else if (!unlockedIdsSet.contains(entry.bridgeId)) {
            potentialIdsSet.add(entry.bridgeId);
          }
        }
      }
    }
  }

  final dedupedRequired = [
    for (final chip in proofRequiredMap.values)
      if (!choiceMemberIds.contains(chip.id)) chip,
  ];

  final sortedClocks = [...clocks]..sort((a, b) => a.days.compareTo(b.days));

  final decisionModes = modesSet.toList();
  final primaryMode = DecisionMode.priorityOrder.firstWhere(
    modesSet.contains,
    orElse: () => DecisionMode.ruleBound,
  );

  int compareBridges(LegalBridge a, LegalBridge b) {
    final c = a.displayOrder.compareTo(b.displayOrder);
    return c != 0 ? c : a.bridgeId.compareTo(b.bridgeId);
  }

  final unlockedBridges = [
    for (final id in unlockedIdsSet)
      if (bridges[id] case final b?) b.forJurisdiction(workflow.jurisdiction),
  ]..sort(compareBridges);

  final potentialBridges = [
    for (final id in potentialIdsSet)
      if (bridges[id] case final b?) b.forJurisdiction(workflow.jurisdiction),
  ]..sort(compareBridges);

  return EvaluationResult(
    workflowId: workflow.workflowId,
    asOf: asOf,
    safetySensitive: workflow.safetySensitive,
    matchedCriteria: matched,
    matchedCriteriaIds: [for (final c in matched) c.id],
    decisionModes: decisionModes,
    stepDecisionModes: stepDecisionModes,
    primaryDecisionMode: primaryMode,
    clocks: sortedClocks,
    proofRequired: dedupedRequired,
    proofChoiceGroups: proofChoiceGroups,
    oververificationWarnings: overWarnings,
    ruleGuardrails: ruleGuardrails,
    fees: fees,
    unlockedBridges: unlockedBridges,
    unlockedBridgeIds: [for (final b in unlockedBridges) b.bridgeId],
    potentialBridges: potentialBridges,
    potentialBridgeIds: [for (final b in potentialBridges) b.bridgeId],
    hasConfirmedBenefitLetter: inputs.entries.any(
      (e) =>
          e.key.startsWith('has_') &&
          e.key.endsWith('benefit_letter') &&
          e.value == 'yes',
    ),
  );
}

/// Enumerates every reachable answer leaf for [workflow] pruning `show_if`.
List<ReachableLeaf> enumerateReachableLeaves(
  RuleWorkflow workflow,
  String asOf,
  Map<String, LegalBridge> bridges,
) {
  final questions = workflow.triageQuestions;
  final leaves = <ReachableLeaf>[];

  void walk(
    int qIdx,
    List<String> pathSegments,
    Map<String, String> answers,
    List<String> optionLabels,
  ) {
    var nextIdx = qIdx;
    while (nextIdx < questions.length &&
        !isQuestionVisible(questions[nextIdx], answers)) {
      nextIdx++;
    }
    if (nextIdx >= questions.length) {
      leaves.add(
        ReachableLeaf(
          pathSegments: pathSegments,
          answers: answers,
          optionLabels: optionLabels,
          evaluation: evaluateWorkflow(workflow, answers, asOf, bridges),
        ),
      );
      return;
    }
    final q = questions[nextIdx];
    for (final opt in q.options) {
      walk(
        nextIdx + 1,
        [...pathSegments, opt.value],
        {...answers, q.id: opt.value},
        [...optionLabels, opt.label],
      );
    }
  }

  walk(0, const [], const {}, const []);
  return leaves;
}

/// Computes minimum remaining questions from [startIdx] given [answers].
int minRemainingSteps(
  List<TriageQuestion> questions,
  int startIdx,
  Map<String, String> answers,
) {
  var nextIdx = startIdx;
  while (nextIdx < questions.length &&
      !isQuestionVisible(questions[nextIdx], answers)) {
    nextIdx++;
  }
  if (nextIdx >= questions.length) return 0;
  final q = questions[nextIdx];
  int? minChild;
  for (final opt in q.options) {
    final sub = minRemainingSteps(questions, nextIdx + 1, {
      ...answers,
      q.id: opt.value,
    });
    if (minChild == null || sub < minChild) minChild = sub;
  }
  return 1 + (minChild ?? 0);
}

/// Computes maximum remaining questions from [startIdx] given [answers].
int maxRemainingSteps(
  List<TriageQuestion> questions,
  int startIdx,
  Map<String, String> answers,
) {
  var nextIdx = startIdx;
  while (nextIdx < questions.length &&
      !isQuestionVisible(questions[nextIdx], answers)) {
    nextIdx++;
  }
  if (nextIdx >= questions.length) return 0;
  final q = questions[nextIdx];
  var maxChild = 0;
  for (final opt in q.options) {
    final sub = maxRemainingSteps(questions, nextIdx + 1, {
      ...answers,
      q.id: opt.value,
    });
    if (sub > maxChild) maxChild = sub;
  }
  return 1 + maxChild;
}

/// Computes Rung 5 & 6 unlocked bridges for [heldProofs] in deterministic order.
List<LegalBridge> findUnlockedBridgesByProofs(
  List<ProofToken> heldProofs,
  Iterable<LegalBridge> bridges,
  String asOf, {
  String? jurisdictionCode,
}) {
  final heldSet = heldProofs.toSet();
  return [
    for (final b in bridges)
      if (b.isEnabledForJurisdiction(jurisdictionCode) &&
          isEffectiveOn(b.effectiveFrom, b.effectiveTo, asOf) &&
          b.fromProofs.any(heldSet.contains))
        b.forJurisdiction(jurisdictionCode),
  ]..sort((a, b) {
    final c = a.displayOrder.compareTo(b.displayOrder);
    return c != 0 ? c : a.bridgeId.compareTo(b.bridgeId);
  });
}

/// Executes all test scenarios in [suite] and returns any conformance failures.
List<ConformanceFailure> runConformanceSuite(
  ConformanceSuite suite,
  Map<String, RuleWorkflow> resolvedWorkflows,
  Map<String, LegalBridge> bridges,
) {
  final failures = <ConformanceFailure>[];
  final workflow = resolvedWorkflows[suite.workflowId];
  if (workflow == null) {
    return [
      ConformanceFailure(
        suiteId: suite.suiteId,
        caseId: '*',
        reason: 'Missing workflow "${suite.workflowId}"',
      ),
    ];
  }

  for (final tc in suite.cases) {
    final res = evaluateWorkflow(workflow, tc.inputs, tc.asOf, bridges);

    final actualIds = [...res.matchedCriteriaIds]..sort();
    final expectedIds = [...tc.expect.matchedCriteriaIds]..sort();
    if (!_listEquals(actualIds, expectedIds)) {
      failures.add(
        ConformanceFailure(
          suiteId: suite.suiteId,
          caseId: tc.id,
          reason:
              'matched_criteria_ids mismatch: expected $expectedIds, got $actualIds',
        ),
      );
    }

    if (tc.expect.decisionModes case final expModes?) {
      final actualModes = [for (final m in res.decisionModes) m.wireValue]
        ..sort();
      final expectedModes = [for (final m in expModes) m.wireValue]..sort();
      if (!_listEquals(actualModes, expectedModes)) {
        failures.add(
          ConformanceFailure(
            suiteId: suite.suiteId,
            caseId: tc.id,
            reason:
                'decision_modes mismatch: expected $expectedModes, got $actualModes',
          ),
        );
      }
    }

    if (tc.expect.stepDecisionModes case final expStepModes?) {
      final actualStepModes = [
        for (final m in res.stepDecisionModes) m.wireValue,
      ];
      final expectedStepModes = [for (final m in expStepModes) m.wireValue];
      if (!_listEquals(actualStepModes, expectedStepModes)) {
        failures.add(
          ConformanceFailure(
            suiteId: suite.suiteId,
            caseId: tc.id,
            reason:
                'step_decision_modes mismatch: expected $expectedStepModes, got $actualStepModes',
          ),
        );
      }
    }

    if (tc.expect.unlockedBridgeIds case final expBridges?) {
      final actualBridges = [...res.unlockedBridgeIds]..sort();
      final expectedBridges = [...expBridges]..sort();
      if (!_listEquals(actualBridges, expectedBridges)) {
        failures.add(
          ConformanceFailure(
            suiteId: suite.suiteId,
            caseId: tc.id,
            reason:
                'unlocked_bridge_ids mismatch: expected $expectedBridges, got $actualBridges',
          ),
        );
      }
    }

    if (tc.expect.mustNotUnlockBridgeIds case final forbidden?) {
      for (final forbiddenId in forbidden) {
        if (res.unlockedBridgeIds.contains(forbiddenId)) {
          failures.add(
            ConformanceFailure(
              suiteId: suite.suiteId,
              caseId: tc.id,
              reason:
                  'must_not_unlock_bridge_ids violated: "$forbiddenId" was unlocked',
            ),
          );
        }
      }
    }

    if (tc.expect.clockDays case final expDays?) {
      final actualDays = [for (final c in res.clocks) if (c.days > 0) c.days];
      if (!_listEquals(actualDays, expDays)) {
        failures.add(
          ConformanceFailure(
            suiteId: suite.suiteId,
            caseId: tc.id,
            reason: 'clock_days mismatch: expected $expDays, got $actualDays',
          ),
        );
      }
    }

    if (tc.expect.clockMailExtraDays case final expMailDays?) {
      final actualMailDays = [
        for (final c in res.clocks)
          if (c.days > 0) c.mailExtraDays ?? 0,
      ];
      if (!_listEquals(actualMailDays, expMailDays)) {
        failures.add(
          ConformanceFailure(
            suiteId: suite.suiteId,
            caseId: tc.id,
            reason:
                'clock_mail_extra_days mismatch: expected $expMailDays, got $actualMailDays',
          ),
        );
      }
    }

    if (tc.expect.requiredProofIds case final expReq?) {
      final actualReq = [for (final p in res.proofRequired) p.id]..sort();
      final expectedReq = [...expReq]..sort();
      if (!_listEquals(actualReq, expectedReq)) {
        failures.add(
          ConformanceFailure(
            suiteId: suite.suiteId,
            caseId: tc.id,
            reason:
                'required_proof_ids mismatch: expected $expectedReq, got $actualReq',
          ),
        );
      }
    }

    if (tc.expect.anyOfProofGroups case final expGroups?) {
      final actualGroups = [
        for (final g in res.proofChoiceGroups)
          ([for (final p in g) p.id]..sort()).join('|'),
      ]..sort();
      final expectedGroups = [
        for (final g in expGroups) ([...g]..sort()).join('|'),
      ]..sort();
      if (!_listEquals(actualGroups, expectedGroups)) {
        failures.add(
          ConformanceFailure(
            suiteId: suite.suiteId,
            caseId: tc.id,
            reason:
                'any_of_proof_groups mismatch: expected $expectedGroups, got $actualGroups',
          ),
        );
      }
    }

    if (tc.expect.feeAmountsUsd case final expFees?) {
      final actualFees = [for (final f in res.fees) f.amountUsd];
      if (!_listEquals(actualFees, expFees)) {
        failures.add(
          ConformanceFailure(
            suiteId: suite.suiteId,
            caseId: tc.id,
            reason:
                'fee_amounts_usd mismatch: expected $expFees, got $actualFees',
          ),
        );
      }
    }

    if (tc.expect.hasOververificationWarning case final expHasOver?) {
      if (res.oververificationWarnings.isNotEmpty != expHasOver) {
        failures.add(
          ConformanceFailure(
            suiteId: suite.suiteId,
            caseId: tc.id,
            reason:
                'has_oververification_warning mismatch: expected $expHasOver',
          ),
        );
      }
    }

    if (tc.expect.safetySensitive case final expSafety?) {
      if (res.safetySensitive != expSafety) {
        failures.add(
          ConformanceFailure(
            suiteId: suite.suiteId,
            caseId: tc.id,
            reason:
                'safety_sensitive mismatch: expected $expSafety, got ${res.safetySensitive}',
          ),
        );
      }
    }
  }

  return failures;
}

bool _listEquals<T>(List<T> a, List<T> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
