import 'enums.dart';

class const DiscretionSpec({
  required final String authorityHolder,
  required final String bounds,
  required final String requiredRecord,
}) {
  factory fromJson(Map<String, Object?> json) => DiscretionSpec(
    authorityHolder: json['authority_holder'] as String,
    bounds: json['bounds'] as String,
    requiredRecord: json['required_record'] as String,
  );

  Map<String, Object?> toJson() => {
    'authority_holder': authorityHolder,
    'bounds': bounds,
    'required_record': requiredRecord,
  };
}

class const LegalBridge({
  required final String bridgeId,
  required final int displayOrder,
  required final int rung,
  required final String jurisdiction,
  required final List<ProofToken> fromProofs,
  required final String fromLabel,
  required final String toProgram,
  required final String toLabel,
  required final String unlockChip,
  required final DecisionMode decisionMode,
  final DiscretionSpec? discretion,
  required final String cite,
  required final String sourceUrl,
  required final String alsoRequires,
  required final String officialUrl,
  required final String officialLabel,
  required final String frictionBypassed,
  required final String coverSlipText,
  final String? oververificationWarning,
  final String? statusNote,
  required final String effectiveFrom,
  required final String? effectiveTo,
  required final String lastVerified,
}) {
  factory fromJson(Map<String, Object?> json) => LegalBridge(
    bridgeId: json['bridge_id'] as String,
    displayOrder: (json['display_order'] as num).toInt(),
    rung: (json['rung'] as num).toInt(),
    jurisdiction: json['jurisdiction'] as String,
    fromProofs: [
      for (final p in json['from_proofs'] as List<Object?>)
        ProofToken.fromWire(p as String),
    ],
    fromLabel: json['from_label'] as String,
    toProgram: json['to_program'] as String,
    toLabel: json['to_label'] as String,
    unlockChip: json['unlock_chip'] as String,
    decisionMode: DecisionMode.fromWire(json['decision_mode'] as String),
    discretion: json['discretion'] == null
        ? null
        : DiscretionSpec.fromJson(json['discretion'] as Map<String, Object?>),
    cite: json['cite'] as String,
    sourceUrl: json['source_url'] as String,
    alsoRequires: json['also_requires'] as String,
    officialUrl: json['official_url'] as String,
    officialLabel: json['official_label'] as String,
    frictionBypassed: json['friction_bypassed'] as String,
    coverSlipText: json['cover_slip_text'] as String,
    oververificationWarning: json['oververification_warning'] as String?,
    statusNote: json['status_note'] as String?,
    effectiveFrom: json['effective_from'] as String,
    effectiveTo: json['effective_to'] as String?,
    lastVerified: json['last_verified'] as String,
  );

  Map<String, Object?> toJson() => {
    'bridge_id': bridgeId,
    'display_order': displayOrder,
    'rung': rung,
    'jurisdiction': jurisdiction,
    'from_proofs': [for (final p in fromProofs) p.wireValue],
    'from_label': fromLabel,
    'to_program': toProgram,
    'to_label': toLabel,
    'unlock_chip': unlockChip,
    'decision_mode': decisionMode.wireValue,
    if (discretion != null) 'discretion': discretion!.toJson(),
    'cite': cite,
    'source_url': sourceUrl,
    'also_requires': alsoRequires,
    'official_url': officialUrl,
    'official_label': officialLabel,
    'friction_bypassed': frictionBypassed,
    'cover_slip_text': coverSlipText,
    if (oververificationWarning != null)
      'oververification_warning': oververificationWarning,
    if (statusNote != null) 'status_note': statusNote,
    'effective_from': effectiveFrom,
    'effective_to': effectiveTo,
    'last_verified': lastVerified,
  };
}
