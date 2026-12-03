import 'bridge.dart';
import 'concept.dart';
import 'enums.dart';
import 'fact.dart';
import 'rule.dart';

/// Compiled offline bundle of resolved Searchlight civic rules, bridges,
/// facts, and concept reconciliation maps.
///
/// Emitted by `civicdesk_compiler` as `/v1/bundle.json` and bundled directly
/// into `apps/civicdesk_app/assets/registry_bundle.json` so native Flutter
/// clients execute 100% offline with zero network calls and zero runtime YAML
/// parsing.
class const CivicRegistryBundle({
  required final String schemaVersion,
  required final String buildId,
  required final int conformanceCasesPassed,
  required final List<RuleWorkflow> workflows,
  required final List<LegalBridge> bridges,
  required final List<FactEntry> facts,
  required final List<ConceptMap> concepts,
}) {
  factory fromJson(Map<String, Object?> json) => CivicRegistryBundle(
    schemaVersion: json['schema_version'] as String? ?? '1.0.0',
    buildId: json['build_id'] as String? ?? 'dev',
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
  );

  Map<String, Object?> toJson() => {
    'schema_version': schemaVersion,
    'build_id': buildId,
    'conformance_cases_passed': conformanceCasesPassed,
    'workflows': [for (final w in workflows) w.toJson()],
    'bridges': [for (final b in bridges) b.toJson()],
    'facts': [for (final f in facts) f.toJson()],
    'concepts': [for (final c in concepts) c.toJson()],
  };

  Map<String, LegalBridge> get bridgesById => {
    for (final b in bridges) b.bridgeId: b,
  };

  List<ProofToken> get availableProofTokens {
    final used = <ProofToken>{for (final b in bridges) ...b.fromProofs};
    return [
      for (final tok in ProofToken.displayOrder)
        if (used.contains(tok)) tok,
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
