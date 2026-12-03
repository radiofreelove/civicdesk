class const ConceptProgramEntry({
  required final String programId,
  required final String jurisdiction,
  required final String programName,
  required final String definition,
  final String? householdBoundary,
  required final String window,
  required final String cite,
  required final String sourceUrl,
}) {
  factory fromJson(Map<String, Object?> json) => ConceptProgramEntry(
    programId: json['program_id'] as String,
    jurisdiction: json['jurisdiction'] as String,
    programName: json['program_name'] as String,
    definition: json['definition'] as String,
    householdBoundary: json['household_boundary'] as String?,
    window: json['window'] as String,
    cite: json['cite'] as String,
    sourceUrl: json['source_url'] as String,
  );

  Map<String, Object?> toJson() => {
    'program_id': programId,
    'jurisdiction': jurisdiction,
    'program_name': programName,
    'definition': definition,
    if (householdBoundary != null) 'household_boundary': householdBoundary,
    'window': window,
    'cite': cite,
    'source_url': sourceUrl,
  };
}

class const ConceptMap({
  required final String conceptId,
  required final String label,
  required final String summary,
  required final List<String> reconciliationAxes,
  required final String divergenceType,
  required final String implicationsOfChange,
  required final List<ConceptProgramEntry> programs,
  required final String lastVerified,
}) {
  factory fromJson(Map<String, Object?> json) => ConceptMap(
    conceptId: json['concept_id'] as String,
    label: json['label'] as String,
    summary: json['summary'] as String,
    reconciliationAxes: [
      for (final item in json['reconciliation_axes'] as List<Object?>)
        item as String,
    ],
    divergenceType: json['divergence_type'] as String,
    implicationsOfChange: json['implications_of_change'] as String,
    programs: [
      for (final item in json['programs'] as List<Object?>)
        ConceptProgramEntry.fromJson(item as Map<String, Object?>),
    ],
    lastVerified: json['last_verified'] as String,
  );

  Map<String, Object?> toJson() => {
    'concept_id': conceptId,
    'label': label,
    'summary': summary,
    'reconciliation_axes': reconciliationAxes,
    'divergence_type': divergenceType,
    'implications_of_change': implicationsOfChange,
    'programs': [for (final p in programs) p.toJson()],
    'last_verified': lastVerified,
  };
}
