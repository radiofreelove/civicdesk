import 'dart:convert';

import '../engine/evaluator.dart';
import '../models/bridge.dart';
import '../models/drift.dart';
import '../models/enums.dart';
import '../models/fact.dart';
import '../models/form_definition.dart';
import '../models/rule.dart';

/// Ensures `common_oververification` / `oververification_warning` text describes
/// a concrete agency document, fee, or procedural demand rather than a generic tip.
final RegExp oververificationDemandRegex = RegExp(
  r'\b(stub|stubs|statement|statements|letter|letters|paper|papers|paperwork|form|forms|record|records|proof|doctor|medical|lawyer|attorney|bank|publish|publication|newspaper|extra|require|requires|required|ask|asks|demand|demands|order|fee|fees|penalty|deposit|diagnosis|diagnoses|history)\b',
  caseSensitive: false,
);

final Map<ProofToken, RegExp> proofTokenLabelPatterns = {
  ProofToken.medicaid: RegExp(
    r'\b(medicaid|ohp|apple health)\b',
    caseSensitive: false,
  ),
  ProofToken.snap: RegExp(r'\b(snap|basic food)\b', caseSensitive: false),
  ProofToken.tanf: RegExp(r'\b(tanf|fep)\b', caseSensitive: false),
  ProofToken.ssi: RegExp(r'\bssi\b', caseSensitive: false),
  ProofToken.wic: RegExp(r'\bwic\b', caseSensitive: false),
  ProofToken.liheap: RegExp(r'\bliheap\b', caseSensitive: false),
  ProofToken.msp: RegExp(r'\b(msp|medicare savings)\b', caseSensitive: false),
  ProofToken.protectiveOrder: RegExp(
    r'\b(fapa|protective order|protection order)\b',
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

/// Validates cross-pillar references and OOTS/checksum invariants for a [FormDefinition].
void validateFormDefinition(
  FormDefinition form, {
  required Map<String, RuleWorkflow> workflows,
  required Map<String, FactEntry> facts,
  required Map<String, LegalBridge> bridges,
}) {
  final formId = form.formId;
  final referencedWorkflows = <RuleWorkflow>[];
  for (final wfId in form.workflowIds) {
    final wf = workflows[wfId];
    if (wf == null || wf.isAbstract) {
      throw StateError(
        'Form "$formId" references missing or abstract workflow "$wfId"',
      );
    }
    referencedWorkflows.add(wf);
  }

  final knownCriteria = <String>{
    for (final wf in referencedWorkflows)
      for (final c in wf.criteria) c.id,
  };
  for (final critId in form.criterionIds) {
    if (!knownCriteria.contains(critId)) {
      throw StateError(
        'Form "$formId" references unknown criterion_id "$critId"',
      );
    }
  }

  for (final bId in form.bridgeIds) {
    if (!bridges.containsKey(bId)) {
      throw StateError('Form "$formId" references unknown bridge_id "$bId"');
    }
  }

  final fieldIds = <String>{};
  for (final field in form.fields) {
    if (!fieldIds.add(field.fieldId)) {
      throw StateError(
        'Form "$formId" defines duplicate field_id "${field.fieldId}"',
      );
    }
    if (!facts.containsKey(field.factRef)) {
      throw StateError(
        'Form "$formId" field "${field.fieldId}" references unknown fact_ref "${field.factRef}"',
      );
    }
  }

  for (final reqId in form.requiredFields) {
    if (!fieldIds.contains(reqId)) {
      throw StateError(
        'Form "$formId" required_fields entry "$reqId" is not defined in fields',
      );
    }
  }
  for (final redId in form.redactedByDefaultFields) {
    if (!fieldIds.contains(redId)) {
      throw StateError(
        'Form "$formId" redacted_by_default_fields entry "$redId" is not defined in fields',
      );
    }
  }

  if ((form.bundledPdfAsset == null) != (form.bundledPdfSha256 == null)) {
    throw StateError(
      'Form "$formId" must declare both bundled_pdf_asset and bundled_pdf_sha256 together',
    );
  }

  if (form.targetType == FormTargetType.printableStatutoryNotice &&
      form.noticeTemplate == null) {
    throw StateError(
      'Form "$formId" with target_type printable_statutory_notice must declare notice_template',
    );
  }
}

/// Validates that a [DriftEntry] links to a resolved criterion and an executable conformance case.
void validateDriftEntry(
  DriftEntry entry, {
  required Map<String, RuleWorkflow> workflows,
  required Set<String> caseIds,
}) {
  final driftId = entry.driftId;
  final wf = workflows[entry.workflowId];
  if (wf == null || wf.isAbstract) {
    throw StateError(
      'Drift entry "$driftId" targets missing or abstract workflow "${entry.workflowId}"',
    );
  }
  final hasCriterion = wf.criteria.any((c) => c.id == entry.criterionId);
  if (!hasCriterion) {
    throw StateError(
      'Drift entry "$driftId" references unknown criterion "${entry.criterionId}" on "${entry.workflowId}"',
    );
  }
  if (!caseIds.contains(entry.conformanceTestCase)) {
    throw StateError(
      'Drift entry "$driftId" references missing conformance test "${entry.conformanceTestCase}"',
    );
  }
}
