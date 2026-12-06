import 'enums.dart';

class const ConformanceExpectation({
  required final List<String> matchedCriteriaIds,
  final List<DecisionMode>? decisionModes,
  final List<DecisionMode>? stepDecisionModes,
  final List<String>? unlockedBridgeIds,
  final List<String>? mustNotUnlockBridgeIds,
  final List<int>? clockDays,
  final List<int>? clockMailExtraDays,
  final List<String>? requiredProofIds,
  final List<List<String>>? anyOfProofGroups,
  final List<num>? feeAmountsUsd,
  final bool? hasOververificationWarning,
  final bool? safetySensitive,
}) {
  factory fromJson(Map<String, Object?> json) => ConformanceExpectation(
    matchedCriteriaIds: [
      for (final s in json['matched_criteria_ids'] as List<Object?>)
        s as String,
    ],
    decisionModes: json['decision_modes'] == null
        ? null
        : [
            for (final m in json['decision_modes'] as List<Object?>)
              DecisionMode.fromWire(m as String),
          ],
    stepDecisionModes: json['step_decision_modes'] == null
        ? null
        : [
            for (final m in json['step_decision_modes'] as List<Object?>)
              DecisionMode.fromWire(m as String),
          ],
    unlockedBridgeIds: json['unlocked_bridge_ids'] == null
        ? null
        : [
            for (final s in json['unlocked_bridge_ids'] as List<Object?>)
              s as String,
          ],
    mustNotUnlockBridgeIds: json['must_not_unlock_bridge_ids'] == null
        ? null
        : [
            for (final s in json['must_not_unlock_bridge_ids'] as List<Object?>)
              s as String,
          ],
    clockDays: json['clock_days'] == null
        ? null
        : [
            for (final n in json['clock_days'] as List<Object?>)
              (n as num).toInt(),
          ],
    clockMailExtraDays: json['clock_mail_extra_days'] == null
        ? null
        : [
            for (final n in json['clock_mail_extra_days'] as List<Object?>)
              (n as num).toInt(),
          ],
    requiredProofIds: json['required_proof_ids'] == null
        ? null
        : [
            for (final s in json['required_proof_ids'] as List<Object?>)
              s as String,
          ],
    anyOfProofGroups: json['any_of_proof_groups'] == null
        ? null
        : [
            for (final group in json['any_of_proof_groups'] as List<Object?>)
              [for (final s in group as List<Object?>) s as String],
          ],
    feeAmountsUsd: json['fee_amounts_usd'] == null
        ? null
        : [for (final n in json['fee_amounts_usd'] as List<Object?>) n as num],
    hasOververificationWarning: json['has_oververification_warning'] as bool?,
    safetySensitive: json['safety_sensitive'] as bool?,
  );

  Map<String, Object?> toJson() => {
    'matched_criteria_ids': matchedCriteriaIds,
    if (decisionModes != null)
      'decision_modes': [for (final m in decisionModes!) m.wireValue],
    if (stepDecisionModes != null)
      'step_decision_modes': [for (final m in stepDecisionModes!) m.wireValue],
    if (unlockedBridgeIds != null) 'unlocked_bridge_ids': unlockedBridgeIds,
    if (mustNotUnlockBridgeIds != null)
      'must_not_unlock_bridge_ids': mustNotUnlockBridgeIds,
    if (clockDays != null) 'clock_days': clockDays,
    if (clockMailExtraDays != null)
      'clock_mail_extra_days': clockMailExtraDays,
    if (requiredProofIds != null) 'required_proof_ids': requiredProofIds,
    if (anyOfProofGroups != null) 'any_of_proof_groups': anyOfProofGroups,
    if (feeAmountsUsd != null) 'fee_amounts_usd': feeAmountsUsd,
    if (hasOververificationWarning != null)
      'has_oververification_warning': hasOververificationWarning,
    if (safetySensitive != null) 'safety_sensitive': safetySensitive,
  };
}

class const ConformanceCase({
  required final String id,
  required final String description,
  required final String origin,
  required final String asOf,
  required final Map<String, Object?> inputs,
  required final ConformanceExpectation expect,
}) {
  factory fromJson(Map<String, Object?> json) => ConformanceCase(
    id: json['id'] as String,
    description: json['description'] as String,
    origin: json['origin'] as String,
    asOf: json['as_of'] as String,
    inputs: json['inputs'] as Map<String, Object?>,
    expect: ConformanceExpectation.fromJson(
      json['expect'] as Map<String, Object?>,
    ),
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'description': description,
    'origin': origin,
    'as_of': asOf,
    'inputs': inputs,
    'expect': expect.toJson(),
  };
}

class const ConformanceSuite({
  required final String suiteId,
  required final String workflowId,
  required final List<ConformanceCase> cases,
}) {
  factory fromJson(Map<String, Object?> json) => ConformanceSuite(
    suiteId: json['suite_id'] as String,
    workflowId: json['workflow_id'] as String,
    cases: [
      for (final c in json['cases'] as List<Object?>)
        ConformanceCase.fromJson(c as Map<String, Object?>),
    ],
  );

  Map<String, Object?> toJson() => {
    'suite_id': suiteId,
    'workflow_id': workflowId,
    'cases': [for (final c in cases) c.toJson()],
  };
}

class const ConformanceFailure({
  required final String suiteId,
  required final String caseId,
  required final String reason,
}) {
  @override
  String toString() => 'CONFORMANCE FAIL [$suiteId / $caseId]: $reason';
}
