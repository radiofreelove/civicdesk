import 'bridge.dart';
import 'concept.dart';
import 'drift.dart';
import 'enums.dart';
import 'evaluation.dart';
import 'fact.dart';
import 'form_definition.dart';
import 'jurisdiction.dart';
import 'rule.dart';

/// Compiled offline bundle of resolved Searchlight civic rules, bridges,
/// facts, concept reconciliation maps, form specs, and verified drift entries.
///
/// Emitted by `civicdesk_compiler` as `/v1/bundle.json` and bundled directly
/// into `apps/civicdesk_app/assets/registry_bundle.json` so native Flutter
/// clients execute 100% offline with zero network calls and zero runtime YAML
/// parsing.
class const CivicRegistryBundle({
  required final String schemaVersion,
  required final String registryDigest,
  final String? commitSha,
  required final int conformanceCasesPassed,
  required final List<RuleWorkflow> workflows,
  required final List<LegalBridge> bridges,
  required final List<FactEntry> facts,
  required final List<ConceptMap> concepts,
  final List<FormDefinition> forms = const [],
  final List<DriftEntry> driftEntries = const [],
}) {
  factory fromJson(Map<String, Object?> json) => CivicRegistryBundle(
    schemaVersion: json['schema_version'] as String? ?? '1.0.0',
    registryDigest:
        json['registry_digest'] as String? ??
        json['build_id'] as String? ??
        'dev',
    commitSha: json['commit_sha'] as String?,
    conformanceCasesPassed:
        (json['conformance_cases_passed'] as num?)?.toInt() ?? 0,
    workflows: [
      for (final raw in (json['workflows'] as List<Object?>? ?? const []))
        RuleWorkflow.fromJson(raw as Map<String, Object?>),
    ],
    bridges: [
      for (final raw in (json['bridges'] as List<Object?>? ?? const []))
        LegalBridge.fromJson(raw as Map<String, Object?>),
    ],
    facts: [
      for (final raw in (json['facts'] as List<Object?>? ?? const []))
        FactEntry.fromJson(raw as Map<String, Object?>),
    ],
    concepts: [
      for (final raw in (json['concepts'] as List<Object?>? ?? const []))
        ConceptMap.fromJson(raw as Map<String, Object?>),
    ],
    forms: [
      for (final raw in (json['forms'] as List<Object?>? ?? const []))
        FormDefinition.fromJson(raw as Map<String, Object?>),
    ],
    driftEntries: [
      for (final raw in (json['drift_entries'] as List<Object?>? ?? const []))
        DriftEntry.fromJson(raw as Map<String, Object?>),
    ],
  );

  Map<String, Object?> toJson() => {
    'schema_version': schemaVersion,
    'registry_digest': registryDigest,
    if (commitSha != null) 'commit_sha': commitSha,
    'conformance_cases_passed': conformanceCasesPassed,
    'workflows': [for (final w in workflows) w.toJson()],
    'bridges': [for (final b in bridges) b.toJson()],
    'facts': [for (final f in facts) f.toJson()],
    'concepts': [for (final c in concepts) c.toJson()],
    'forms': [for (final f in forms) f.toJson()],
    'drift_entries': [for (final d in driftEntries) d.toJson()],
  };

  Map<String, LegalBridge> get bridgesById => {
    for (final b in bridges) b.bridgeId: b,
  };

  Map<String, FactEntry> get factsById => {
    for (final f in facts) f.factId: f,
  };

  Map<String, FormDefinition> get formsById => {
    for (final f in forms) f.formId: f,
  };

  List<JurisdictionConfig> get activeJurisdictions {
    final codes = <String>{for (final w in workflows) w.jurisdiction};
    final ordered = <JurisdictionConfig>[
      for (final state in JurisdictionRegistry.allStates)
        if (codes.contains(state.code)) state,
    ];
    for (final code in codes) {
      if (!ordered.any((s) => s.code == code)) {
        ordered.add(JurisdictionRegistry.resolve(code));
      }
    }
    return ordered.isNotEmpty
        ? ordered
        : const [JurisdictionRegistry.defaultJurisdiction];
  }

  List<RuleWorkflow> workflowsForJurisdiction(String jurisdictionCode) {
    final matching = [
      for (final w in workflows)
        if (w.jurisdiction == jurisdictionCode) w,
    ];
    matching.sort((a, b) => (a.homeOrder ?? 99).compareTo(b.homeOrder ?? 99));
    return matching;
  }

  List<LegalBridge> bridgesForJurisdiction(String jurisdictionCode) => [
    for (final b in bridges)
      if (b.isEnabledForJurisdiction(jurisdictionCode))
        b.forJurisdiction(jurisdictionCode),
  ];

  List<ProofToken> availableProofTokensForJurisdiction(
    String jurisdictionCode,
  ) {
    final activeBridges = bridgesForJurisdiction(jurisdictionCode);
    final used = <ProofToken>{for (final b in activeBridges) ...b.fromProofs};
    return [
      for (final tok in ProofToken.displayOrder)
        if (used.contains(tok)) tok,
    ];
  }

  List<RuleWorkflow> get safetyWorkflows => [
    for (final w in workflows)
      if (w.safetySensitive) w,
  ];

  List<ProofToken> get availableProofTokens {
    final used = <ProofToken>{for (final b in bridges) ...b.fromProofs};
    return [
      for (final tok in ProofToken.displayOrder)
        if (used.contains(tok)) tok,
    ];
  }

  List<FormDefinition> formsForEvaluation(
    RuleWorkflow workflow,
    EvaluationResult eval,
  ) {
    final matched = eval.matchedCriteriaIds.toSet();
    final unlocked = eval.unlockedBridgeIds.toSet();
    return [
      for (final form in forms)
        if (form.workflowIds.contains(workflow.workflowId) &&
            ((form.criterionIds.isEmpty && form.bridgeIds.isEmpty) ||
                form.criterionIds.any(matched.contains) ||
                form.bridgeIds.any(unlocked.contains)))
          form,
    ];
  }

  RuleWorkflow? workflowById(String workflowId) {
    for (final w in workflows) {
      if (w.workflowId == workflowId) return w;
    }
    return null;
  }

  RuleWorkflow? workflowBySlug(String slug) {
    final clean = slug.replaceAll(RegExp(r'^/+|/+$'), '');
    for (final w in workflows) {
      if (w.slug == clean) return w;
    }
    return null;
  }
}
