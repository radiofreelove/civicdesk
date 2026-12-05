import 'dart:convert';
import 'dart:io';

import 'package:civicdesk_core/civicdesk_core.dart';
import 'package:json_schema/json_schema.dart';
import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

class LoadedRegistry {
  const LoadedRegistry({
    required this.facts,
    required this.concepts,
    required this.bridges,
    required this.rawWorkflows,
    required this.resolvedWorkflows,
    required this.suites,
    required this.forms,
    required this.driftEntries,
  });

  final Map<String, FactEntry> facts;
  final Map<String, ConceptMap> concepts;
  final Map<String, LegalBridge> bridges;
  final Map<String, RuleWorkflow> rawWorkflows;
  final Map<String, RuleWorkflow> resolvedWorkflows;
  final List<ConformanceSuite> suites;
  final Map<String, FormDefinition> forms;
  final List<DriftEntry> driftEntries;
}

/// Recursively converts `package:yaml` [YamlMap]/[YamlList] trees into plain
/// JSON-compatible Dart `Map<String, Object?>` / `List<Object?>` structures.
Object? _toPlainJson(Object? node) => switch (node) {
  final YamlMap map => <String, Object?>{
    for (final entry in map.entries)
      entry.key.toString(): _toPlainJson(entry.value),
  },
  final YamlList list => <Object?>[for (final item in list) _toPlainJson(item)],
  final Map<Object?, Object?> map => <String, Object?>{
    for (final entry in map.entries)
      entry.key.toString(): _toPlainJson(entry.value),
  },
  final List<Object?> list => <Object?>[
    for (final item in list) _toPlainJson(item),
  ],
  _ => node,
};

List<String> _walkYamlFiles(String dirPath) {
  final dir = Directory(dirPath);
  if (!dir.existsSync()) return const [];
  final results = <String>[];
  for (final entity in dir.listSync(recursive: true, followLinks: false)) {
    if (entity is File) {
      final ext = p.extension(entity.path).toLowerCase();
      if (ext == '.yaml' || ext == '.yml') {
        results.add(entity.path);
      }
    }
  }
  results.sort();
  return results;
}

JsonSchema _loadSchema(String schemaDir, String fileName) {
  final raw = File(p.join(schemaDir, fileName)).readAsStringSync();
  final decoded = jsonDecode(raw) as Map<String, Object?>;
  return JsonSchema.create(decoded, schemaVersion: SchemaVersion.draft2020_12);
}

Map<String, Object?> _parseAndValidateYaml(String filePath, JsonSchema schema) {
  final rawYaml = File(filePath).readAsStringSync();
  final parsed = _toPlainJson(loadYaml(rawYaml));
  if (parsed is! Map<String, Object?>) {
    throw FormatException('Expected YAML mapping at top level in $filePath');
  }
  final result = schema.validate(parsed);
  if (!result.isValid) {
    final details = result.errors
        .map((e) => '${e.instancePath}: ${e.message}')
        .join('; ');
    throw FormatException('Schema validation failed for $filePath: $details');
  }
  return parsed;
}

/// Loads all 4 Searchlight pillars from `<rootDir>/registry`, validates each
/// YAML document against Draft 2020-12 JSON Schemas, resolves inheritance, and
/// enforces Question Protocol and oververification linters.
LoadedRegistry loadAndValidateRegistry(String rootDir, {String? asOf}) {
  final regDir = p.join(rootDir, 'registry');
  final schemaDir = p.join(regDir, 'schemas');

  final factSchema = _loadSchema(schemaDir, 'fact.schema.json');
  final conceptSchema = _loadSchema(schemaDir, 'concept.schema.json');
  final bridgeSchema = _loadSchema(schemaDir, 'bridge.schema.json');
  final ruleSchema = _loadSchema(schemaDir, 'rule.schema.json');
  final testSchema = _loadSchema(schemaDir, 'test.schema.json');
  final formSchema = _loadSchema(schemaDir, 'form.schema.json');
  final driftSchema = _loadSchema(schemaDir, 'drift.schema.json');

  final facts = <String, FactEntry>{};
  for (final file in _walkYamlFiles(p.join(regDir, 'facts'))) {
    final json = _parseAndValidateYaml(file, factSchema);
    final entry = FactEntry.fromJson(json);
    if (facts.containsKey(entry.factId)) {
      throw StateError('Duplicate fact_id "${entry.factId}" in $file');
    }
    facts[entry.factId] = entry;
  }

  final concepts = <String, ConceptMap>{};
  for (final file in _walkYamlFiles(p.join(regDir, 'concepts'))) {
    final json = _parseAndValidateYaml(file, conceptSchema);
    final entry = ConceptMap.fromJson(json);
    if (concepts.containsKey(entry.conceptId)) {
      throw StateError('Duplicate concept_id "${entry.conceptId}" in $file');
    }
    concepts[entry.conceptId] = entry;
  }

  final bridges = <String, LegalBridge>{};
  final bridgeOrdersByJur = <String, Set<int>>{};
  for (final file in _walkYamlFiles(p.join(regDir, 'bridges'))) {
    final json = _parseAndValidateYaml(file, bridgeSchema);
    final entry = LegalBridge.fromJson(json);
    if (bridges.containsKey(entry.bridgeId)) {
      throw StateError('Duplicate bridge_id "${entry.bridgeId}" in $file');
    }
    final jurOrders = bridgeOrdersByJur.putIfAbsent(
      entry.jurisdiction,
      () => <int>{},
    );
    if (!jurOrders.add(entry.displayOrder)) {
      throw StateError(
        'Duplicate bridge display_order ${entry.displayOrder} in jurisdiction "${entry.jurisdiction}" ($file)',
      );
    }
    validateBridgeInvariants(entry);
    bridges[entry.bridgeId] = entry;
  }

  final rawWorkflows = <String, RuleWorkflow>{};
  for (final file in _walkYamlFiles(p.join(regDir, 'rules'))) {
    final json = _parseAndValidateYaml(file, ruleSchema);
    final entry = RuleWorkflow.fromJson(json);
    if (rawWorkflows.containsKey(entry.workflowId)) {
      throw StateError('Duplicate workflow_id "${entry.workflowId}" in $file');
    }
    rawWorkflows[entry.workflowId] = entry;
  }

  final resolvedWorkflows = <String, RuleWorkflow>{};
  final homeOrdersByJur = <String, Set<int>>{};
  for (final MapEntry(key: id, value: wf) in rawWorkflows.entries) {
    final resolved = resolveWorkflowInheritance(wf, rawWorkflows);
    if (!resolved.isAbstract) {
      final order = resolved.homeOrder;
      if (order == null) {
        throw StateError(
          'Concrete workflow "$id" must specify a numeric home_order',
        );
      }
      final jurHomeOrders = homeOrdersByJur.putIfAbsent(
        resolved.jurisdiction,
        () => <int>{},
      );
      if (!jurHomeOrders.add(order)) {
        throw StateError(
          'Duplicate home_order $order in jurisdiction "${resolved.jurisdiction}" on workflow "$id"',
        );
      }
    }
    final wfAsOf =
        asOf ??
        resolveAsOfDate(
          jurisdiction: JurisdictionRegistry.resolve(resolved.jurisdiction),
        );
    validateResolvedWorkflow(
      resolved,
      facts: facts,
      bridges: bridges,
      asOf: wfAsOf,
    );
    resolvedWorkflows[id] = resolved;
  }

  final suites = <ConformanceSuite>[];
  final suiteIds = <String>{};
  final caseIds = <String>{};
  for (final file in _walkYamlFiles(p.join(regDir, 'tests'))) {
    final json = _parseAndValidateYaml(file, testSchema);
    final suite = ConformanceSuite.fromJson(json);
    if (!suiteIds.add(suite.suiteId)) {
      throw StateError('Duplicate suite_id "${suite.suiteId}" in $file');
    }
    if (!resolvedWorkflows.containsKey(suite.workflowId)) {
      throw StateError(
        'Conformance suite "${suite.suiteId}" targets missing workflow "${suite.workflowId}"',
      );
    }
    for (final tc in suite.cases) {
      if (!caseIds.add(tc.id)) {
        throw StateError('Duplicate conformance case id "${tc.id}" in $file');
      }
    }
    suites.add(suite);
  }

  final coveredWorkflows = {for (final s in suites) s.workflowId};
  for (final MapEntry(key: id, value: wf) in resolvedWorkflows.entries) {
    if (!wf.isAbstract && !coveredWorkflows.contains(id)) {
      throw StateError(
        'Concrete workflow "$id" has zero conformance tests in registry/tests/',
      );
    }
  }

  final forms = <String, FormDefinition>{};
  for (final file in _walkYamlFiles(p.join(regDir, 'forms'))) {
    final json = _parseAndValidateYaml(file, formSchema);
    final form = FormDefinition.fromJson(json);
    if (forms.containsKey(form.formId)) {
      throw StateError('Duplicate form_id "${form.formId}" in $file');
    }
    validateFormDefinition(
      form,
      workflows: resolvedWorkflows,
      facts: facts,
      bridges: bridges,
    );
    forms[form.formId] = form;
  }

  final driftEntries = <DriftEntry>[];
  final driftIds = <String>{};
  for (final file in _walkYamlFiles(p.join(regDir, 'drift'))) {
    final json = _parseAndValidateYaml(file, driftSchema);
    final entry = DriftEntry.fromJson(json);
    if (!driftIds.add(entry.driftId)) {
      throw StateError('Duplicate drift_id "${entry.driftId}" in $file');
    }
    validateDriftEntry(entry, workflows: resolvedWorkflows, caseIds: caseIds);
    driftEntries.add(entry);
  }
  driftEntries.sort((a, b) => b.observedDate.compareTo(a.observedDate));

  return LoadedRegistry(
    facts: facts,
    concepts: concepts,
    bridges: bridges,
    rawWorkflows: rawWorkflows,
    resolvedWorkflows: resolvedWorkflows,
    suites: suites,
    forms: forms,
    driftEntries: driftEntries,
  );
}
