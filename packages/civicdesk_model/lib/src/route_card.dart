import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:meta/meta.dart';

import 'services.dart';

/// A visitor communication or filing channel on a [RouteCard].
@immutable
final class CardContactChannel {
  const CardContactChannel({
    required this.type,
    required this.label,
    required this.value,
    this.smsBody,
  });

  factory CardContactChannel.fromJson(Map<String, Object?> json) {
    return CardContactChannel(
      type: ContactChannelType.parse(_requireString(json, 'type')),
      label: _requireString(json, 'label'),
      value: _requireString(json, 'value'),
      smsBody: _optionalString(json, 'sms_body'),
    );
  }

  final ContactChannelType type;
  final String label;
  final String value;
  final String? smsBody;

  Map<String, Object?> toJson() => {
    'type': type.id,
    'label': label,
    'value': value,
    if (smsBody != null) 'sms_body': smsBody,
  };
}

/// A yes/no claim checked weekly against an official page or court PDF.
@immutable
final class CardAssertion {
  const CardAssertion({
    required this.id,
    required this.question,
    required this.expectedAnswer,
    this.minConfidence = 0.85,
  });

  factory CardAssertion.fromJson(Map<String, Object?> json) {
    return CardAssertion(
      id: _requireString(json, 'id'),
      question: _requireString(json, 'question'),
      expectedAnswer: _requireBool(json, 'expected_answer'),
      minConfidence: (json['min_confidence'] as num?)?.toDouble() ?? 0.85,
    );
  }

  final String id;
  final String question;
  final bool expectedAnswer;
  final double minConfidence;

  Map<String, Object?> toJson() => {
    'id': id,
    'question': question,
    'expected_answer': expectedAnswer,
    'min_confidence': minConfidence,
  };
}

/// A primary official government or court source watched for drift.
@immutable
final class CardSource {
  const CardSource({
    required this.label,
    required this.url,
    required this.kind,
    this.lastCheckedSha256,
  });

  factory CardSource.fromJson(Map<String, Object?> json) {
    return CardSource(
      label: _requireString(json, 'label'),
      url: _requireString(json, 'url'),
      kind: _requireString(json, 'kind'),
      lastCheckedSha256: json['last_checked_sha256'] as String?,
    );
  }

  final String label;
  final String url;
  final String kind;
  final String? lastCheckedSha256;

  Map<String, Object?> toJson() => {
    'label': label,
    'url': url,
    'kind': kind,
    if (lastCheckedSha256 != null) 'last_checked_sha256': lastCheckedSha256,
  };
}

/// A pre-written, person-reviewed civic guide card stored in `routes/`.
@immutable
final class RouteCard {
  const RouteCard({
    required this.id,
    required this.slug,
    required this.state,
    required this.service,
    required this.status,
    required this.lastChecked,
    required this.title,
    required this.summary,
    required this.office,
    required this.feeSummary,
    required this.typicalTimeline,
    required this.ctaLabel,
    required this.officialUrl,
    required this.officialDomain,
    required this.whatHappensNext,
    required this.feeWaiverGuidance,
    required this.privacyAndSafetyGuidance,
    required this.beforeYouStartItems,
    required this.contactChannels,
    this.missingDocumentsGuidance,
    this.hasFeeWaiver,
    this.allowedOfficialTerms = const [],
    this.prerequisites = const [],
    this.assertions = const [],
    this.sources = const [],
  });

  factory RouteCard.fromJson(Map<String, Object?> json) {
    final stateCode = _requireString(json, 'state');
    final state = CivicState.tryParse(stateCode);
    if (state == null) {
      throw FormatException('Unknown state code: $stateCode');
    }
    final serviceId = _requireString(json, 'service');
    final service = CivicServiceId.tryParse(serviceId);
    if (service == null) {
      throw FormatException('Unknown service id: $serviceId');
    }
    return RouteCard(
      id: _requireString(json, 'id'),
      slug: _requireString(json, 'slug'),
      state: state,
      service: service,
      status: CardStatus.parse(_requireString(json, 'status')),
      lastChecked: _requireString(json, 'last_checked'),
      title: _requireString(json, 'title'),
      summary: _requireString(json, 'summary'),
      office: _requireString(json, 'office'),
      feeSummary: _requireString(json, 'fee_summary'),
      typicalTimeline: _requireString(json, 'typical_timeline'),
      ctaLabel: _requireString(json, 'cta_label'),
      officialUrl: _requireString(json, 'official_url'),
      officialDomain: _requireString(json, 'official_domain'),
      whatHappensNext: _requireString(json, 'what_happens_next'),
      feeWaiverGuidance: _requireString(json, 'fee_waiver_guidance'),
      privacyAndSafetyGuidance: _requireString(
        json,
        'privacy_and_safety_guidance',
      ),
      beforeYouStartItems: _requireStringList(json, 'before_you_start_items'),
      contactChannels: _requireObjectList(
        json,
        'contact_channels',
        CardContactChannel.fromJson,
      ),
      missingDocumentsGuidance: _optionalString(
        json,
        'missing_documents_guidance',
      ),
      hasFeeWaiver: _optionalBool(json, 'has_fee_waiver'),
      allowedOfficialTerms: _optionalStringList(json, 'allowed_official_terms'),
      prerequisites: [
        for (final raw in _optionalStringList(json, 'prerequisites'))
          PrerequisiteId.parse(raw),
      ],
      assertions: _optionalObjectList(
        json,
        'assertions',
        CardAssertion.fromJson,
      ),
      sources: _optionalObjectList(json, 'sources', CardSource.fromJson),
    );
  }

  final String id;
  final String slug;
  final CivicState state;
  final CivicServiceId service;
  final CardStatus status;
  final String lastChecked;
  final String title;
  final String summary;
  final String office;
  final String feeSummary;
  final String typicalTimeline;
  final String ctaLabel;
  final String officialUrl;
  final String officialDomain;
  final String whatHappensNext;
  final String feeWaiverGuidance;
  final String privacyAndSafetyGuidance;
  final List<String> beforeYouStartItems;
  final List<CardContactChannel> contactChannels;
  final String? missingDocumentsGuidance;
  final bool? hasFeeWaiver;
  final List<String> allowedOfficialTerms;
  final List<PrerequisiteId> prerequisites;
  final List<CardAssertion> assertions;
  final List<CardSource> sources;

  /// Canonical relative web path on civicdesk.net.
  String get routePath => '/${state.code}/$slug/';

  /// Whether the "Can I ask for a fee waiver?" drawer should be shown.
  bool get showFeeWaiverDrawer {
    if (hasFeeWaiver != null) {
      return hasFeeWaiver!;
    }
    return service != CivicServiceId.crisisSupport &&
        id != 'us_national_safety_support';
  }

  /// Computes a deterministic SHA-256 hex digest of this card's JSON payload.
  String contentDigest() {
    final encoded = jsonEncode(toJson());
    return sha256.convert(utf8.encode(encoded)).toString();
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'slug': slug,
    'state': state.code,
    'service': service.id,
    'status': status.id,
    'last_checked': lastChecked,
    'title': title,
    'summary': summary,
    'office': office,
    'fee_summary': feeSummary,
    'typical_timeline': typicalTimeline,
    'cta_label': ctaLabel,
    'official_url': officialUrl,
    'official_domain': officialDomain,
    'what_happens_next': whatHappensNext,
    'fee_waiver_guidance': feeWaiverGuidance,
    'privacy_and_safety_guidance': privacyAndSafetyGuidance,
    'before_you_start_items': beforeYouStartItems,
    'contact_channels': [for (final c in contactChannels) c.toJson()],
    if (missingDocumentsGuidance != null)
      'missing_documents_guidance': missingDocumentsGuidance,
    if (hasFeeWaiver != null) 'has_fee_waiver': hasFeeWaiver,
    'allowed_official_terms': allowedOfficialTerms,
    'prerequisites': [for (final p in prerequisites) p.id],
    'assertions': [for (final a in assertions) a.toJson()],
    'sources': [for (final s in sources) s.toJson()],
  };
}

String _requireString(Map<String, Object?> map, String key) {
  final value = map[key];
  if (value is! String || value.trim().isEmpty) {
    throw FormatException('Missing or empty string field "$key".');
  }
  return value;
}

String? _optionalString(Map<String, Object?> map, String key) {
  final value = map[key];
  if (value == null) {
    return null;
  }
  if (value is! String) {
    throw FormatException('Expected string field "$key".');
  }
  if (value.trim().isEmpty) {
    return null;
  }
  return value;
}

bool _requireBool(Map<String, Object?> map, String key) {
  final value = map[key];
  if (value is! bool) {
    throw FormatException('Missing boolean field "$key".');
  }
  return value;
}

bool? _optionalBool(Map<String, Object?> map, String key) {
  final value = map[key];
  if (value == null) {
    return null;
  }
  if (value is! bool) {
    throw FormatException('Expected boolean field "$key".');
  }
  return value;
}

List<String> _requireStringList(Map<String, Object?> map, String key) {
  final value = map[key];
  if (value is! List<Object?>) {
    throw FormatException('Missing list field "$key".');
  }
  return [
    for (final item in value)
      if (item is String)
        item
      else
        throw FormatException('Non-string item inside "$key".'),
  ];
}

List<String> _optionalStringList(Map<String, Object?> map, String key) {
  final value = map[key];
  if (value == null) {
    return const [];
  }
  return _requireStringList(map, key);
}

List<T> _requireObjectList<T>(
  Map<String, Object?> map,
  String key,
  T Function(Map<String, Object?>) parse,
) {
  final value = map[key];
  if (value is! List<Object?>) {
    throw FormatException('Missing object list field "$key".');
  }
  return [
    for (final item in value)
      if (item is Map<String, Object?>)
        parse(item)
      else
        throw FormatException('Invalid object inside "$key".'),
  ];
}

List<T> _optionalObjectList<T>(
  Map<String, Object?> map,
  String key,
  T Function(Map<String, Object?>) parse,
) {
  if (map[key] == null) {
    return const [];
  }
  return _requireObjectList(map, key, parse);
}
