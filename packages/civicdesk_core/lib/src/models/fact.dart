import 'enums.dart';

class const AuthoritativeSource({
  required final String agency,
  required final String system,
  required final String url,
}) {
  factory fromJson(Map<String, Object?> json) => AuthoritativeSource(
    agency: json['agency'] as String,
    system: json['system'] as String,
    url: json['url'] as String,
  );

  Map<String, Object?> toJson() => {
    'agency': agency,
    'system': system,
    'url': url,
  };
}

class const CorrectionProcess({
  required final String summary,
  required final String url,
}) {
  factory fromJson(Map<String, Object?> json) => CorrectionProcess(
    summary: json['summary'] as String,
    url: json['url'] as String,
  );

  Map<String, Object?> toJson() => {'summary': summary, 'url': url};
}

class const FactEntry({
  required final String factId,
  required final String label,
  required final String plainDescription,
  required final AuthoritativeSource authoritativeSource,
  required final String verificationMechanism,
  required final FactVolatility volatility,
  required final int? typicalValidityDays,
  required final CorrectionProcess correctionProcess,
  required final String lastVerified,
}) {
  factory fromJson(Map<String, Object?> json) => FactEntry(
    factId: json['fact_id'] as String,
    label: json['label'] as String,
    plainDescription: json['plain_description'] as String,
    authoritativeSource: AuthoritativeSource.fromJson(
      json['authoritative_source'] as Map<String, Object?>,
    ),
    verificationMechanism: json['verification_mechanism'] as String,
    volatility: FactVolatility.fromWire(json['volatility'] as String),
    typicalValidityDays: (json['typical_validity_days'] as num?)?.toInt(),
    correctionProcess: CorrectionProcess.fromJson(
      json['correction_process'] as Map<String, Object?>,
    ),
    lastVerified: json['last_verified'] as String,
  );

  Map<String, Object?> toJson() => {
    'fact_id': factId,
    'label': label,
    'plain_description': plainDescription,
    'authoritative_source': authoritativeSource.toJson(),
    'verification_mechanism': verificationMechanism,
    'volatility': volatility.wireValue,
    'typical_validity_days': typicalValidityDays,
    'correction_process': correctionProcess.toJson(),
    'last_verified': lastVerified,
  };
}
