import 'enums.dart';

/// Declarative field specification inside a CivicDesk form, statutory notice,
/// or 1-to-1 portal transfer sheet.
class const FormFieldSpec({
  required final String fieldId,
  required final String label,
  required final String portalFieldLabel,
  required final FormFieldInputType inputType,
  required final String factRef,
  final bool optional = false,
  final bool sensitive = false,
  final String? placeholder,
  final String? helpNote,
  final String? defaultValue,
  final Map<String, Object?>? deemedNotRequiredWhen,
  final String? deemingReason,
}) {
  factory fromJson(Map<String, Object?> json) => FormFieldSpec(
    fieldId: json['field_id'] as String,
    label: json['label'] as String,
    portalFieldLabel: json['portal_field_label'] as String,
    inputType: FormFieldInputType.fromWire(json['input_type'] as String),
    factRef: json['fact_ref'] as String,
    optional: (json['optional'] as bool?) ?? false,
    sensitive: (json['sensitive'] as bool?) ?? false,
    placeholder: json['placeholder'] as String?,
    helpNote: json['help_note'] as String?,
    defaultValue: json['default_value'] as String?,
    deemedNotRequiredWhen:
        json['deemed_not_required_when'] as Map<String, Object?>?,
    deemingReason: json['deeming_reason'] as String?,
  );

  Map<String, Object?> toJson() => {
    'field_id': fieldId,
    'label': label,
    'portal_field_label': portalFieldLabel,
    'input_type': inputType.wireValue,
    'fact_ref': factRef,
    'optional': optional,
    'sensitive': sensitive,
    if (placeholder != null) 'placeholder': placeholder,
    if (helpNote != null) 'help_note': helpNote,
    if (defaultValue != null) 'default_value': defaultValue,
    if (deemedNotRequiredWhen != null)
      'deemed_not_required_when': deemedNotRequiredWhen,
    if (deemingReason != null) 'deeming_reason': deemingReason,
  };
}

/// Template metadata for printable/PDF Oregon statutory tenant notices.
class const NoticeTemplateSpec({
  required final String heading,
  required final String statutoryRecipientLabel,
  final int? supportsMailPlusDays,
  required final List<String> bodyParagraphs,
  required final String signatureLabel,
}) {
  factory fromJson(Map<String, Object?> json) => NoticeTemplateSpec(
    heading: json['heading'] as String,
    statutoryRecipientLabel: json['statutory_recipient_label'] as String,
    supportsMailPlusDays:
        (json['supports_mail_plus_days'] as num?)?.toInt(),
    bodyParagraphs: [
      for (final p in json['body_paragraphs'] as List<Object?>) p as String,
    ],
    signatureLabel: json['signature_label'] as String,
  );

  Map<String, Object?> toJson() => {
    'heading': heading,
    'statutory_recipient_label': statutoryRecipientLabel,
    if (supportsMailPlusDays != null)
      'supports_mail_plus_days': supportsMailPlusDays,
    'body_paragraphs': bodyParagraphs,
    'signature_label': signatureLabel,
  };
}

/// Declarative definition mapping canonical facts and OOTS minimal-disclosure
/// rules to official PDFs, printable statutory notices, and portal transfer
/// sheets (`registry/forms/*.yaml`).
class const FormDefinition({
  required final String formId,
  required final String title,
  required final String shortTitle,
  required final FormTargetType targetType,
  required final String jurisdiction,
  required final List<String> workflowIds,
  final List<String> criterionIds = const [],
  final List<String> bridgeIds = const [],
  required final String cite,
  required final String sourceUrl,
  required final String sourceRetrieved,
  final String? formRevisionDate,
  final String? officialPdfUrl,
  final String? bundledPdfAsset,
  final String? bundledPdfSha256,
  required final bool safetySensitive,
  final String? deemingSummary,
  final String? sharedComputerWarning,
  required final List<String> requiredFields,
  required final List<String> redactedByDefaultFields,
  final NoticeTemplateSpec? noticeTemplate,
  required final List<FormFieldSpec> fields,
}) {
  factory fromJson(Map<String, Object?> json) => FormDefinition(
    formId: json['form_id'] as String,
    title: json['title'] as String,
    shortTitle: json['short_title'] as String,
    targetType: FormTargetType.fromWire(json['target_type'] as String),
    jurisdiction: json['jurisdiction'] as String,
    workflowIds: [
      for (final id in json['workflow_ids'] as List<Object?>) id as String,
    ],
    criterionIds: [
      for (final id in (json['criterion_ids'] as List<Object?>? ?? const []))
        id as String,
    ],
    bridgeIds: [
      for (final id in (json['bridge_ids'] as List<Object?>? ?? const []))
        id as String,
    ],
    cite: json['cite'] as String,
    sourceUrl: json['source_url'] as String,
    sourceRetrieved: json['source_retrieved'] as String,
    formRevisionDate: json['form_revision_date'] as String?,
    officialPdfUrl: json['official_pdf_url'] as String?,
    bundledPdfAsset: json['bundled_pdf_asset'] as String?,
    bundledPdfSha256: json['bundled_pdf_sha256'] as String?,
    safetySensitive: json['safety_sensitive'] as bool,
    deemingSummary: json['deeming_summary'] as String?,
    sharedComputerWarning: json['shared_computer_warning'] as String?,
    requiredFields: [
      for (final f in json['required_fields'] as List<Object?>) f as String,
    ],
    redactedByDefaultFields: [
      for (final f in json['redacted_by_default_fields'] as List<Object?>)
        f as String,
    ],
    noticeTemplate: json['notice_template'] == null
        ? null
        : NoticeTemplateSpec.fromJson(
            json['notice_template'] as Map<String, Object?>,
          ),
    fields: [
      for (final f in json['fields'] as List<Object?>)
        FormFieldSpec.fromJson(f as Map<String, Object?>),
    ],
  );

  Map<String, Object?> toJson() => {
    'form_id': formId,
    'title': title,
    'short_title': shortTitle,
    'target_type': targetType.wireValue,
    'jurisdiction': jurisdiction,
    'workflow_ids': workflowIds,
    if (criterionIds.isNotEmpty) 'criterion_ids': criterionIds,
    if (bridgeIds.isNotEmpty) 'bridge_ids': bridgeIds,
    'cite': cite,
    'source_url': sourceUrl,
    'source_retrieved': sourceRetrieved,
    if (formRevisionDate != null) 'form_revision_date': formRevisionDate,
    if (officialPdfUrl != null) 'official_pdf_url': officialPdfUrl,
    if (bundledPdfAsset != null) 'bundled_pdf_asset': bundledPdfAsset,
    if (bundledPdfSha256 != null) 'bundled_pdf_sha256': bundledPdfSha256,
    'safety_sensitive': safetySensitive,
    if (deemingSummary != null) 'deeming_summary': deemingSummary,
    if (sharedComputerWarning != null)
      'shared_computer_warning': sharedComputerWarning,
    'required_fields': requiredFields,
    'redacted_by_default_fields': redactedByDefaultFields,
    if (noticeTemplate != null) 'notice_template': noticeTemplate!.toJson(),
    'fields': [for (final f in fields) f.toJson()],
  };

  static final RegExp _trailingCiteSuffix = RegExp(
    r'\s*\((?:[^()]|\([^()]*\))*(?:ORS|OAR|RCW|WAC|Utah Code|UCJA|GR|C\.F\.R\.|U\.S\.C\.)(?:[^()]|\([^()]*\))*\)\s*$',
  );

  /// Whether any field on this form is conditionally deemed unnecessary when
  /// the resident holds an active means-tested benefit proof letter.
  bool get usesBenefitDeeming {
    bool mentionsBenefitVar(Object? node) => switch (node) {
      final List<Object?> items => items.any(mentionsBenefitVar),
      final Map<String, Object?> map =>
        map['var'] == 'active_means_tested_benefit' ||
            map.values.any(mentionsBenefitVar),
      _ => false,
    };
    return fields.any(
      (f) =>
          f.deemedNotRequiredWhen != null &&
          mentionsBenefitVar(f.deemedNotRequiredWhen),
    );
  }

  /// Form title with any redundant trailing statutory citation stripped so
  /// appending `($cite)` never renders duplicate back-to-back citations.
  String get cleanTitle {
    final trimmed = title.trim();
    if (trimmed.endsWith('($cite)')) {
      return trimmed.substring(0, trimmed.length - cite.length - 2).trimRight();
    }
    return trimmed.replaceFirst(_trailingCiteSuffix, '').trimRight();
  }

  /// Canonical single-citation heading (`<Title> (<cite>)`).
  String get displayHeading => '$cleanTitle ($cite)';
}
