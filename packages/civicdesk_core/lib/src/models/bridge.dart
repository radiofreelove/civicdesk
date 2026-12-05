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

class const BridgeStateOverride({
  final bool enabled = true,
  final String? fromLabel,
  final String? toLabel,
  final String? unlockChip,
  final String? alsoRequires,
  final String? officialUrl,
  final String? officialLabel,
  final String? statusNote,
  final bool hasExplicitStatusNote = false,
}) {
  factory fromJson(Map<String, Object?> json) => BridgeStateOverride(
    enabled: (json['enabled'] as bool?) ?? true,
    fromLabel: json['from_label'] as String?,
    toLabel: json['to_label'] as String?,
    unlockChip: json['unlock_chip'] as String?,
    alsoRequires: json['also_requires'] as String?,
    officialUrl: json['official_url'] as String?,
    officialLabel: json['official_label'] as String?,
    statusNote: json['status_note'] as String?,
    hasExplicitStatusNote: json.containsKey('status_note'),
  );

  Map<String, Object?> toJson() => {
    if (!enabled) 'enabled': false,
    if (fromLabel != null) 'from_label': fromLabel,
    if (toLabel != null) 'to_label': toLabel,
    if (unlockChip != null) 'unlock_chip': unlockChip,
    if (alsoRequires != null) 'also_requires': alsoRequires,
    if (officialUrl != null) 'official_url': officialUrl,
    if (officialLabel != null) 'official_label': officialLabel,
    if (hasExplicitStatusNote) 'status_note': statusNote,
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
  final Map<String, BridgeStateOverride>? stateOverrides,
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
    stateOverrides: json['state_overrides'] == null
        ? null
        : {
            for (final e
                in (json['state_overrides'] as Map<String, Object?>).entries)
              e.key: BridgeStateOverride.fromJson(
                e.value as Map<String, Object?>,
              ),
          },
  );

  bool isEnabledForJurisdiction(String? jurisdictionCode) {
    if (jurisdictionCode == null || jurisdictionCode == 'us-fed') return true;
    if (jurisdiction != 'us-fed' && jurisdiction != jurisdictionCode) {
      return false;
    }
    final ov = stateOverrides?[jurisdictionCode];
    return ov?.enabled ?? true;
  }

  /// Projects a federal (`us-fed`) bridge onto [jurisdictionCode] when a state
  /// override is configured, keeping raw `/v1/bridges.json` state-neutral.
  LegalBridge forJurisdiction(String? jurisdictionCode) {
    if (jurisdictionCode == null) return this;
    final ov = stateOverrides?[jurisdictionCode];
    if (ov == null) return this;
    return LegalBridge(
      bridgeId: bridgeId,
      displayOrder: displayOrder,
      rung: rung,
      jurisdiction: jurisdiction,
      fromProofs: fromProofs,
      fromLabel: ov.fromLabel ?? fromLabel,
      toProgram: toProgram,
      toLabel: ov.toLabel ?? toLabel,
      unlockChip: ov.unlockChip ?? unlockChip,
      decisionMode: decisionMode,
      discretion: discretion,
      cite: cite,
      sourceUrl: sourceUrl,
      alsoRequires: ov.alsoRequires ?? alsoRequires,
      officialUrl: ov.officialUrl ?? officialUrl,
      officialLabel: ov.officialLabel ?? officialLabel,
      frictionBypassed: frictionBypassed,
      coverSlipText: coverSlipText,
      oververificationWarning: oververificationWarning,
      statusNote: ov.hasExplicitStatusNote ? ov.statusNote : statusNote,
      effectiveFrom: effectiveFrom,
      effectiveTo: effectiveTo,
      lastVerified: lastVerified,
      stateOverrides: stateOverrides,
    );
  }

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
    if (stateOverrides != null && stateOverrides!.isNotEmpty)
      'state_overrides': {
        for (final e in stateOverrides!.entries) e.key: e.value.toJson(),
      },
  };
}
