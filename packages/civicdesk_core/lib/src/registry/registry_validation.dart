import 'dart:convert';

import '../engine/evaluator.dart';
import '../models/bridge.dart';
import '../models/enums.dart';
import '../models/fact.dart';
import '../models/rule.dart';

/// Ensures `common_oververification` / `oververification_warning` text describes
/// a concrete agency document, fee, or procedural demand rather than a generic tip.
final RegExp oververificationDemandRegex = RegExp(
  r'\b(stub|stubs|statement|statements|letter|letters|paper|papers|paperwork|form|forms|record|records|proof|doctor|medical|lawyer|attorney|bank|publish|publication|newspaper|extra|require|requires|required|ask|asks|demand|demands|order|fee|fees|penalty|deposit|diagnosis|diagnoses|history)\b',
  caseSensitive: false,
);

final Map<ProofToken, RegExp> proofTokenLabelPatterns = {
  ProofToken.medicaid: RegExp(r'\b(medicaid|ohp)\b', caseSensitive: false),
  ProofToken.snap: RegExp(r'\bsnap\b', caseSensitive: false),
  ProofToken.tanf: RegExp(r'\btanf\b', caseSensitive: false),
  ProofToken.ssi: RegExp(r'\bssi\b', caseSensitive: false),
  ProofToken.wic: RegExp(r'\bwic\b', caseSensitive: false),
  ProofToken.liheap: RegExp(r'\bliheap\b', caseSensitive: false),
  ProofToken.msp: RegExp(r'\b(msp|medicare savings)\b', caseSensitive: false),
  ProofToken.protectiveOrder: RegExp(
    r'\b(fapa|protective order)\b',
    caseSensitive: false,
  ),
};

/// Enforces CivicDesk's Question Protocol:
/// every visible triage question must change the evaluation outcome, and no two
/// sibling options may produce identical leaf passes.
void assertQuestionProtocol(
  RuleWorkflow workflow,
  Map<String, LegalBridge> bridges,
  String asOf,
) {
  final questions = workflow.triageQuestions;
  if (questions.isEmpty) return;

  String leafSignature(Map<String, String> answers) {
    final res = evaluateWorkflow(workflow, answers, asOf, bridges);
    return jsonEncode({
      'criteria': res.matchedCriteriaIds,
      'unlocked': res.unlockedBridgeIds,
    });
  }

  String collectSubtreeSignatures(int qIdx, Map<String, String> answers) {
    var nextIdx = qIdx;
    while (nextIdx < questions.length &&
        !isQuestionVisible(questions[nextIdx], answers)) {
      nextIdx++;
    }
    if (nextIdx >= questions.length) {
      return leafSignature(answers);
    }
    final q = questions[nextIdx];
    final optionSigs = [
      for (final opt in q.options)
        collectSubtreeSignatures(nextIdx + 1, {...answers, q.id: opt.value}),
    ];
    final uniqueSigs = optionSigs.toSet();
    if (uniqueSigs.length < 2) {
      throw StateError(
        'Question Protocol violation in "${workflow.workflowId}" at question "${q.id}" (context ${jsonEncode(answers)}): all options produce identical outcomes',
      );
    }
    if (uniqueSigs.length < q.options.length) {
      throw StateError(
        'Sibling leaf duplication in "${workflow.workflowId}" at question "${q.id}" (context ${jsonEncode(answers)}): two or more options produce identical passes',
      );
    }
    return optionSigs.join('||');
  }

  collectSubtreeSignatures(0, const {});
}

/// Validates bridge invariants (discretion bounds, oververification demand check,
/// and strict `from_proofs` / `from_label` parity).
void validateBridgeInvariants(LegalBridge bridge) {
  if ((bridge.decisionMode == DecisionMode.judgmentBound ||
          bridge.decisionMode == DecisionMode.localVaries) &&
      bridge.discretion == null) {
    throw StateError(
      'Bridge "${bridge.bridgeId}" has decision_mode "${bridge.decisionMode.wireValue}" and must declare discretion bounds',
    );
  }

  if (bridge.oververificationWarning case final warning?
      when !oververificationDemandRegex.hasMatch(warning)) {
    throw StateError(
      'Bridge "${bridge.bridgeId}" oververification_warning must name a specific document, fee, or agency demand',
    );
  }

  for (final MapEntry(key: token, value: pattern)
      in proofTokenLabelPatterns.entries) {
    final inList = bridge.fromProofs.contains(token);
    final inLabel = pattern.hasMatch(bridge.fromLabel);
    if (inList && !inLabel) {
      throw StateError(
        'Bridge "${bridge.bridgeId}" lists "${token.wireValue}" in from_proofs but omits it from from_label "${bridge.fromLabel}"',
      );
    }
    if (!inList && inLabel) {
      throw StateError(
        'Bridge "${bridge.bridgeId}" mentions "${token.wireValue}" in from_label "${bridge.fromLabel}" without listing it in from_proofs',
      );
    }
  }
}

/// Validates resolved workflow cross-references, discretion bounds,
/// oververification demand rules, and Question Protocol compliance.
void validateResolvedWorkflow(
  RuleWorkflow resolved, {
  required Map<String, FactEntry> facts,
  required Map<String, LegalBridge> bridges,
  required String asOf,
}) {
  final id = resolved.workflowId;
  for (final c in resolved.criteria) {
    if (!facts.containsKey(c.verification.factRef)) {
      throw StateError(
        'Workflow "$id" criterion "${c.id}" references unknown fact_ref "${c.verification.factRef}"',
      );
    }
    if ((c.decisionMode == DecisionMode.judgmentBound ||
            c.decisionMode == DecisionMode.localVaries) &&
        c.discretion == null) {
      throw StateError(
        'Workflow "$id" criterion "${c.id}" has decision_mode "${c.decisionMode.wireValue}" and must declare discretion bounds',
      );
    }
    if (c.verification.commonOververification case final over?
        when !oververificationDemandRegex.hasMatch(over)) {
      throw StateError(
        'Workflow "$id" criterion "${c.id}" common_oververification must describe a specific document, fee, or agency demand (move general tips to rule_guardrail)',
      );
    }
    if (c.unlocksBridges case final unlocks?) {
      for (final entry in unlocks) {
        if (!bridges.containsKey(entry.bridgeId)) {
          throw StateError(
            'Workflow "$id" criterion "${c.id}" references unknown bridge "${entry.bridgeId}"',
          );
        }
      }
    }
  }

  if (!resolved.isAbstract) {
    assertQuestionProtocol(resolved, bridges, asOf);
  }
}
