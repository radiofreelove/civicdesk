import 'enums.dart';

/// Zero-PII record in CivicDesk's Verified Agency & Counter Drift Log
/// (`registry/drift/*.yaml`), closing the Algedonic feedback loop between live
/// counter/agency mismatches and conformance tests.
class const DriftEntry({
  required final String driftId,
  required final String workflowId,
  required final String criterionId,
  required final String observedDate,
  required final DriftActorType actorType,
  required final String actorLabel,
  required final String observedPractice,
  required final String legalRequirement,
  required final String cite,
  required final String sourceUrl,
  required final DriftResolutionStatus resolutionStatus,
  required final String resolutionSummary,
  required final String conformanceTestCase,
}) {
  factory fromJson(Map<String, Object?> json) => DriftEntry(
    driftId: json['drift_id'] as String,
    workflowId: json['workflow_id'] as String,
    criterionId: json['criterion_id'] as String,
    observedDate: json['observed_date'] as String,
    actorType: DriftActorType.fromWire(json['actor_type'] as String),
    actorLabel: json['actor_label'] as String,
    observedPractice: json['observed_practice'] as String,
    legalRequirement: json['legal_requirement'] as String,
    cite: json['cite'] as String,
    sourceUrl: json['source_url'] as String,
    resolutionStatus: DriftResolutionStatus.fromWire(
      json['resolution_status'] as String,
    ),
    resolutionSummary: json['resolution_summary'] as String,
    conformanceTestCase: json['conformance_test_case'] as String,
  );

  Map<String, Object?> toJson() => {
    'drift_id': driftId,
    'workflow_id': workflowId,
    'criterion_id': criterionId,
    'observed_date': observedDate,
    'actor_type': actorType.wireValue,
    'actor_label': actorLabel,
    'observed_practice': observedPractice,
    'legal_requirement': legalRequirement,
    'cite': cite,
    'source_url': sourceUrl,
    'resolution_status': resolutionStatus.wireValue,
    'resolution_summary': resolutionSummary,
    'conformance_test_case': conformanceTestCase,
  };
}
