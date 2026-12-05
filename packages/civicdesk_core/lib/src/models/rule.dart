import 'bridge.dart';
import 'enums.dart';

class const ProofChip({
  required final String id,
  required final String label,
  required final IconName icon,
}) {
  factory fromJson(Map<String, Object?> json) => ProofChip(
    id: json['id'] as String,
    label: json['label'] as String,
    icon: IconName.fromWire(json['icon'] as String),
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'label': label,
    'icon': icon.wireValue,
  };
}

class const AlternateClockDays({
  required final int days,
  required final String label,
}) {
  factory fromJson(Map<String, Object?> json) => AlternateClockDays(
    days: (json['days'] as num).toInt(),
    label: json['label'] as String,
  );

  Map<String, Object?> toJson() => {'days': days, 'label': label};
}

class const RuleClock({
  required final ClockTrigger trigger,
  required final String startLabel,
  required final String deadlineLabel,
  required final String afterLabel,
  required final String consequence,
  required final int days,
  required final ClockUnit unit,
  final int? mailExtraDays,
  final String? baseOptionLabel,
  final AlternateClockDays? alternateDays,
  final String? pastDeadlineNote,
  final int? pastLeadStep,
  required final String icsTitle,
}) {
  factory fromJson(Map<String, Object?> json) => RuleClock(
    trigger: ClockTrigger.fromWire(json['trigger'] as String),
    startLabel: json['start_label'] as String,
    deadlineLabel: json['deadline_label'] as String,
    afterLabel: json['after_label'] as String,
    consequence: json['consequence'] as String,
    days: (json['days'] as num).toInt(),
    unit: ClockUnit.fromWire(json['unit'] as String),
    mailExtraDays: (json['mail_extra_days'] as num?)?.toInt(),
    baseOptionLabel: json['base_option_label'] as String?,
    alternateDays: json['alternate_days'] == null
        ? null
        : AlternateClockDays.fromJson(
            json['alternate_days'] as Map<String, Object?>,
          ),
    pastDeadlineNote: json['past_deadline_note'] as String?,
    pastLeadStep: (json['past_lead_step'] as num?)?.toInt(),
    icsTitle: json['ics_title'] as String,
  );

  Map<String, Object?> toJson() => {
    'trigger': trigger.wireValue,
    'start_label': startLabel,
    'deadline_label': deadlineLabel,
    'after_label': afterLabel,
    'consequence': consequence,
    'days': days,
    'unit': unit.wireValue,
    if (mailExtraDays != null) 'mail_extra_days': mailExtraDays,
    if (baseOptionLabel != null) 'base_option_label': baseOptionLabel,
    if (alternateDays != null) 'alternate_days': alternateDays!.toJson(),
    if (pastDeadlineNote != null) 'past_deadline_note': pastDeadlineNote,
    if (pastLeadStep != null) 'past_lead_step': pastLeadStep,
    'ics_title': icsTitle,
  };
}

sealed class BridgeUnlockEntry {
  const BridgeUnlockEntry();

  String get bridgeId;

  Object toJson();

  static BridgeUnlockEntry fromJson(Object? raw) => switch (raw) {
    final String id => UnconditionalBridgeUnlock(id),
    {'bridge_id': final String id} => ConditionalBridgeUnlock(
      bridgeId: id,
      unlockIf: raw['unlock_if'] as Map<String, Object?>?,
    ),
    _ => throw FormatException('Invalid unlocks_bridges entry: $raw'),
  };
}

final class const UnconditionalBridgeUnlock(@override final String bridgeId)
    extends BridgeUnlockEntry {
  this : super();

  @override
  Object toJson() => bridgeId;
}

final class const ConditionalBridgeUnlock({
  @override required final String bridgeId,
  final Map<String, Object?>? unlockIf,
}) extends BridgeUnlockEntry {
  this : super();

  @override
  Object toJson() => {
    'bridge_id': bridgeId,
    if (unlockIf != null) 'unlock_if': unlockIf,
  };
}

class const StructuredFee({
  required final num amountUsd,
  final num? maxAmountUsd,
  final bool? waiverEligible,
  required final String cite,
  required final String effectiveFrom,
}) {
  factory fromJson(Map<String, Object?> json) => StructuredFee(
    amountUsd: json['amount_usd'] as num,
    maxAmountUsd: json['max_amount_usd'] as num?,
    waiverEligible: json['waiver_eligible'] as bool?,
    cite: json['cite'] as String,
    effectiveFrom: json['effective_from'] as String,
  );

  Map<String, Object?> toJson() => {
    'amount_usd': amountUsd,
    if (maxAmountUsd != null) 'max_amount_usd': maxAmountUsd,
    if (waiverEligible != null) 'waiver_eligible': waiverEligible,
    'cite': cite,
    'effective_from': effectiveFrom,
  };
}

class const FollowUpUpdateItem({
  required final String label,
  required final String detail,
  required final String url,
}) {
  factory fromJson(Map<String, Object?> json) => FollowUpUpdateItem(
    label: json['label'] as String,
    detail: json['detail'] as String,
    url: json['url'] as String,
  );

  Map<String, Object?> toJson() => {
    'label': label,
    'detail': detail,
    'url': url,
  };
}

class const CriterionVerification({
  required final String factRef,
  required final String legallySufficient,
  required final List<ProofChip> proofRequired,
  final List<ProofChip>? proofAnyOf,
  required final String? commonOververification,
  final String? ruleGuardrail,
}) {
  factory fromJson(Map<String, Object?> json) => CriterionVerification(
    factRef: json['fact_ref'] as String,
    legallySufficient: json['legally_sufficient'] as String,
    proofRequired: [
      for (final p in json['proof_required'] as List<Object?>)
        ProofChip.fromJson(p as Map<String, Object?>),
    ],
    proofAnyOf: json['proof_any_of'] == null
        ? null
        : [
            for (final p in json['proof_any_of'] as List<Object?>)
              ProofChip.fromJson(p as Map<String, Object?>),
          ],
    commonOververification: json['common_oververification'] as String?,
    ruleGuardrail: json['rule_guardrail'] as String?,
  );

  Map<String, Object?> toJson() => {
    'fact_ref': factRef,
    'legally_sufficient': legallySufficient,
    'proof_required': [for (final p in proofRequired) p.toJson()],
    if (proofAnyOf != null)
      'proof_any_of': [for (final p in proofAnyOf!) p.toJson()],
    'common_oververification': commonOververification,
    if (ruleGuardrail != null) 'rule_guardrail': ruleGuardrail,
  };
}

class const BackgroundReference({
  required final String label,
  required final String url,
  required final String note,
}) {
  factory fromJson(Map<String, Object?> json) => BackgroundReference(
    label: json['label'] as String,
    url: json['url'] as String,
    note: json['note'] as String,
  );

  Map<String, Object?> toJson() => {'label': label, 'url': url, 'note': note};
}

class const ActionStep({
  required final int order,
  required final String label,
  required final String feeLabel,
  final StructuredFee? fee,
  required final List<ChannelId> channels,
  final String? officialUrl,
  final String? officialLabel,
  final String? calloutNote,
  final String? coverSlipNote,
  final List<FollowUpUpdateItem>? alsoUpdate,
}) {
  factory fromJson(Map<String, Object?> json) => ActionStep(
    order: (json['order'] as num).toInt(),
    label: json['label'] as String,
    feeLabel: json['fee_label'] as String,
    fee: json['fee'] == null
        ? null
        : StructuredFee.fromJson(json['fee'] as Map<String, Object?>),
    channels: [
      for (final ch in json['channels'] as List<Object?>)
        ChannelId.fromWire(ch as String),
    ],
    officialUrl: json['official_url'] as String?,
    officialLabel: json['official_label'] as String?,
    calloutNote: json['callout_note'] as String?,
    coverSlipNote: json['cover_slip_note'] as String?,
    alsoUpdate: json['also_update'] == null
        ? null
        : [
            for (final item in json['also_update'] as List<Object?>)
              FollowUpUpdateItem.fromJson(item as Map<String, Object?>),
          ],
  );

  Map<String, Object?> toJson() => {
    'order': order,
    'label': label,
    'fee_label': feeLabel,
    if (fee != null) 'fee': fee!.toJson(),
    'channels': [for (final ch in channels) ch.wireValue],
    'official_url': officialUrl,
    if (officialLabel != null) 'official_label': officialLabel,
    if (calloutNote != null) 'callout_note': calloutNote,
    if (coverSlipNote != null) 'cover_slip_note': coverSlipNote,
    if (alsoUpdate != null)
      'also_update': [for (final item in alsoUpdate!) item.toJson()],
  };
}

class const RuleCriterion({
  required final String id,
  final String? replaces,
  final String? effectiveFrom,
  final String? effectiveTo,
  final bool hasExplicitEffectiveTo = false,
  required final AuthorityLayer authorityLayer,
  required final String cite,
  required final String sourceUrl,
  required final String sourceRetrieved,
  required final DecisionMode decisionMode,
  required final DiscretionSpec? discretion,
  required final CriterionVerification verification,
  required final Map<String, Object?> when,
  final List<RuleClock>? clocks,
  final List<BridgeUnlockEntry>? unlocksBridges,
  required final ActionStep actionStep,
  final QuestionScopeNote? sequenceNote,
  final BackgroundReference? backgroundReference,
}) {
  factory fromJson(Map<String, Object?> json) => RuleCriterion(
    id: json['id'] as String,
    replaces: json['replaces'] as String?,
    effectiveFrom: json['effective_from'] as String?,
    effectiveTo: json['effective_to'] as String?,
    hasExplicitEffectiveTo: json.containsKey('effective_to'),
    authorityLayer: AuthorityLayer.fromWire(json['authority_layer'] as String),
    cite: json['cite'] as String,
    sourceUrl: json['source_url'] as String,
    sourceRetrieved: json['source_retrieved'] as String,
    decisionMode: DecisionMode.fromWire(json['decision_mode'] as String),
    discretion: json['discretion'] == null
        ? null
        : DiscretionSpec.fromJson(json['discretion'] as Map<String, Object?>),
    verification: CriterionVerification.fromJson(
      json['verification'] as Map<String, Object?>,
    ),
    when: json['when'] as Map<String, Object?>,
    clocks: json['clocks'] == null
        ? null
        : [
            for (final clk in json['clocks'] as List<Object?>)
              RuleClock.fromJson(clk as Map<String, Object?>),
          ],
    unlocksBridges: json['unlocks_bridges'] == null
        ? null
        : [
            for (final u in json['unlocks_bridges'] as List<Object?>)
              BridgeUnlockEntry.fromJson(u),
          ],
    actionStep: ActionStep.fromJson(
      json['action_step'] as Map<String, Object?>,
    ),
    sequenceNote: json['sequence_note'] == null
        ? null
        : QuestionScopeNote.fromJson(
            json['sequence_note'] as Map<String, Object?>,
          ),
    backgroundReference: json['background_reference'] == null
        ? null
        : BackgroundReference.fromJson(
            json['background_reference'] as Map<String, Object?>,
          ),
  );

  Map<String, Object?> toJson() => {
    'id': id,
    if (replaces != null) 'replaces': replaces,
    if (effectiveFrom != null) 'effective_from': effectiveFrom,
    if (hasExplicitEffectiveTo) 'effective_to': effectiveTo,
    'authority_layer': authorityLayer.wireValue,
    'cite': cite,
    'source_url': sourceUrl,
    'source_retrieved': sourceRetrieved,
    'decision_mode': decisionMode.wireValue,
    'discretion': discretion?.toJson(),
    'verification': verification.toJson(),
    'when': when,
    if (clocks != null) 'clocks': [for (final clk in clocks!) clk.toJson()],
    if (unlocksBridges != null)
      'unlocks_bridges': [for (final u in unlocksBridges!) u.toJson()],
    'action_step': actionStep.toJson(),
    if (sequenceNote != null) 'sequence_note': sequenceNote!.toJson(),
    if (backgroundReference != null)
      'background_reference': backgroundReference!.toJson(),
  };

  RuleCriterion copyWith({
    String? id,
    String? replaces,
    String? cite,
    String? sourceUrl,
    String? sourceRetrieved,
    CriterionVerification? verification,
    Map<String, Object?>? when,
    ActionStep? actionStep,
  }) => RuleCriterion(
    id: id ?? this.id,
    replaces: replaces ?? this.replaces,
    effectiveFrom: effectiveFrom,
    effectiveTo: effectiveTo,
    hasExplicitEffectiveTo: hasExplicitEffectiveTo,
    authorityLayer: authorityLayer,
    cite: cite ?? this.cite,
    sourceUrl: sourceUrl ?? this.sourceUrl,
    sourceRetrieved: sourceRetrieved ?? this.sourceRetrieved,
    decisionMode: decisionMode,
    discretion: discretion,
    verification: verification ?? this.verification,
    when: when ?? this.when,
    clocks: clocks,
    unlocksBridges: unlocksBridges,
    actionStep: actionStep ?? this.actionStep,
    sequenceNote: sequenceNote,
    backgroundReference: backgroundReference,
  );

  RuleCriterion applyOverride(CriterionOverride ov) => copyWith(
    cite: ov.cite,
    sourceUrl: ov.sourceUrl,
    sourceRetrieved: ov.sourceRetrieved,
    verification: CriterionVerification(
      factRef: verification.factRef,
      legallySufficient: verification.legallySufficient,
      proofRequired: verification.proofRequired,
      proofAnyOf: verification.proofAnyOf,
      commonOververification: ov.hasExplicitCommonOververification
          ? ov.commonOververification
          : verification.commonOververification,
      ruleGuardrail: ov.hasExplicitRuleGuardrail
          ? ov.ruleGuardrail
          : verification.ruleGuardrail,
    ),
    actionStep: ActionStep(
      order: actionStep.order,
      label: ov.label ?? actionStep.label,
      feeLabel: ov.feeLabel ?? actionStep.feeLabel,
      fee: actionStep.fee,
      channels: actionStep.channels,
      officialUrl: ov.hasExplicitOfficialUrl
          ? ov.officialUrl
          : actionStep.officialUrl,
      officialLabel: ov.hasExplicitOfficialLabel
          ? ov.officialLabel
          : actionStep.officialLabel,
      calloutNote: ov.hasExplicitCalloutNote
          ? ov.calloutNote
          : actionStep.calloutNote,
      coverSlipNote: ov.hasExplicitCoverSlipNote
          ? ov.coverSlipNote
          : actionStep.coverSlipNote,
      alsoUpdate: actionStep.alsoUpdate,
    ),
  );
}

class const CriterionOverride({
  required final String id,
  final String? cite,
  final String? sourceUrl,
  final String? sourceRetrieved,
  final String? label,
  final String? officialUrl,
  final bool hasExplicitOfficialUrl = false,
  final String? officialLabel,
  final bool hasExplicitOfficialLabel = false,
  final String? calloutNote,
  final bool hasExplicitCalloutNote = false,
  final String? coverSlipNote,
  final bool hasExplicitCoverSlipNote = false,
  final String? feeLabel,
  final String? commonOververification,
  final bool hasExplicitCommonOververification = false,
  final String? ruleGuardrail,
  final bool hasExplicitRuleGuardrail = false,
}) {
  factory fromJson(Map<String, Object?> json) => CriterionOverride(
    id: json['id'] as String,
    cite: json['cite'] as String?,
    sourceUrl: json['source_url'] as String?,
    sourceRetrieved: json['source_retrieved'] as String?,
    label: json['label'] as String?,
    officialUrl: json['official_url'] as String?,
    hasExplicitOfficialUrl: json.containsKey('official_url'),
    officialLabel: json['official_label'] as String?,
    hasExplicitOfficialLabel: json.containsKey('official_label'),
    calloutNote: json['callout_note'] as String?,
    hasExplicitCalloutNote: json.containsKey('callout_note'),
    coverSlipNote: json['cover_slip_note'] as String?,
    hasExplicitCoverSlipNote: json.containsKey('cover_slip_note'),
    feeLabel: json['fee_label'] as String?,
    commonOververification: json['common_oververification'] as String?,
    hasExplicitCommonOververification: json.containsKey(
      'common_oververification',
    ),
    ruleGuardrail: json['rule_guardrail'] as String?,
    hasExplicitRuleGuardrail: json.containsKey('rule_guardrail'),
  );

  Map<String, Object?> toJson() => {
    'id': id,
    if (cite != null) 'cite': cite,
    if (sourceUrl != null) 'source_url': sourceUrl,
    if (sourceRetrieved != null) 'source_retrieved': sourceRetrieved,
    if (label != null) 'label': label,
    if (hasExplicitOfficialUrl) 'official_url': officialUrl,
    if (hasExplicitOfficialLabel) 'official_label': officialLabel,
    if (hasExplicitCalloutNote) 'callout_note': calloutNote,
    if (hasExplicitCoverSlipNote) 'cover_slip_note': coverSlipNote,
    if (feeLabel != null) 'fee_label': feeLabel,
    if (hasExplicitCommonOververification)
      'common_oververification': commonOververification,
    if (hasExplicitRuleGuardrail) 'rule_guardrail': ruleGuardrail,
  };
}

class const TriageOption({
  required final String value,
  required final String label,
  final String? cue,
  required final IconName icon,
}) {
  factory fromJson(Map<String, Object?> json) => TriageOption(
    value: json['value'] as String,
    label: json['label'] as String,
    cue: json['cue'] as String?,
    icon: IconName.fromWire(json['icon'] as String),
  );

  Map<String, Object?> toJson() => {
    'value': value,
    'label': label,
    if (cue != null) 'cue': cue,
    'icon': icon.wireValue,
  };
}

class const QuestionScopeNote({
  required final String text,
  final String? linkLabel,
  final String? url,
}) {
  factory fromJson(Map<String, Object?> json) => QuestionScopeNote(
    text: json['text'] as String,
    linkLabel: json['link_label'] as String?,
    url: json['url'] as String?,
  );

  Map<String, Object?> toJson() => {
    'text': text,
    if (linkLabel != null) 'link_label': linkLabel,
    if (url != null) 'url': url,
  };
}

class const TriageQuestion({
  required final String id,
  required final String prompt,
  final Map<String, Object?>? showIf,
  final QuestionScopeNote? scopeNote,
  final String? hiddenNote,
  required final List<TriageOption> options,
}) {
  factory fromJson(Map<String, Object?> json) => TriageQuestion(
    id: json['id'] as String,
    prompt: json['prompt'] as String,
    showIf: json['show_if'] as Map<String, Object?>?,
    scopeNote: json['scope_note'] == null
        ? null
        : QuestionScopeNote.fromJson(
            json['scope_note'] as Map<String, Object?>,
          ),
    hiddenNote: json['hidden_note'] as String?,
    options: [
      for (final opt in json['options'] as List<Object?>)
        TriageOption.fromJson(opt as Map<String, Object?>),
    ],
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'prompt': prompt,
    if (showIf != null) 'show_if': showIf,
    if (scopeNote != null) 'scope_note': scopeNote!.toJson(),
    if (hiddenNote != null) 'hidden_note': hiddenNote,
    'options': [for (final opt in options) opt.toJson()],
  };
}

class const NoticeMatcher({
  required final String title,
  required final String highlightLabel,
  required final String hint,
}) {
  factory fromJson(Map<String, Object?> json) => NoticeMatcher(
    title: json['title'] as String,
    highlightLabel: json['highlight_label'] as String,
    hint: json['hint'] as String,
  );

  Map<String, Object?> toJson() => {
    'title': title,
    'highlight_label': highlightLabel,
    'hint': hint,
  };
}

class const SupportLine({
  required final String label,
  required final String phoneDisplay,
  required final String phoneHref,
  final String? textNote,
}) {
  factory fromJson(Map<String, Object?> json) => SupportLine(
    label: json['label'] as String,
    phoneDisplay: json['phone_display'] as String,
    phoneHref: json['phone_href'] as String,
    textNote: json['text_note'] as String?,
  );

  Map<String, Object?> toJson() => {
    'label': label,
    'phone_display': phoneDisplay,
    'phone_href': phoneHref,
    if (textNote != null) 'text_note': textNote,
  };
}

class const RuleWorkflow({
  required final String workflowId,
  final String? extendsWorkflowId,
  final bool isAbstract = false,
  final int? homeOrder,
  required final DomainId domain,
  required final String jurisdiction,
  required final String jurisdictionLabel,
  required final String slug,
  required final String title,
  required final String shortTitle,
  final String? homeCue,
  required final String summaryLine,
  required final IconName icon,
  required final bool safetySensitive,
  final SupportLine? supportLine,
  required final String effectiveFrom,
  required final String? effectiveTo,
  required final String lastVerified,
  final NoticeMatcher? noticeMatcher,
  required final List<TriageQuestion> triageQuestions,
  required final List<RuleCriterion> criteria,
  final List<CriterionOverride>? criterionOverrides,
}) {
  factory fromJson(Map<String, Object?> json) => RuleWorkflow(
    workflowId: json['workflow_id'] as String,
    extendsWorkflowId: json['extends'] as String?,
    isAbstract: (json['abstract'] as bool?) ?? false,
    homeOrder: (json['home_order'] as num?)?.toInt(),
    domain: DomainId.fromWire(json['domain'] as String),
    jurisdiction: json['jurisdiction'] as String,
    jurisdictionLabel: json['jurisdiction_label'] as String,
    slug: json['slug'] as String,
    title: json['title'] as String,
    shortTitle: json['short_title'] as String,
    homeCue: json['home_cue'] as String?,
    summaryLine: json['summary_line'] as String,
    icon: IconName.fromWire(json['icon'] as String),
    safetySensitive: json['safety_sensitive'] as bool,
    supportLine: json['support_line'] == null
        ? null
        : SupportLine.fromJson(json['support_line'] as Map<String, Object?>),
    effectiveFrom: json['effective_from'] as String,
    effectiveTo: json['effective_to'] as String?,
    lastVerified: json['last_verified'] as String,
    noticeMatcher: json['notice_matcher'] == null
        ? null
        : NoticeMatcher.fromJson(
            json['notice_matcher'] as Map<String, Object?>,
          ),
    triageQuestions: [
      for (final q in json['triage_questions'] as List<Object?>)
        TriageQuestion.fromJson(q as Map<String, Object?>),
    ],
    criteria: [
      for (final c in json['criteria'] as List<Object?>)
        RuleCriterion.fromJson(c as Map<String, Object?>),
    ],
    criterionOverrides: json['criterion_overrides'] == null
        ? null
        : [
            for (final ov in json['criterion_overrides'] as List<Object?>)
              CriterionOverride.fromJson(ov as Map<String, Object?>),
          ],
  );

  Map<String, Object?> toJson() => {
    'workflow_id': workflowId,
    'extends': extendsWorkflowId,
    'abstract': isAbstract,
    if (homeOrder != null) 'home_order': homeOrder,
    'domain': domain.wireValue,
    'jurisdiction': jurisdiction,
    'jurisdiction_label': jurisdictionLabel,
    'slug': slug,
    'title': title,
    'short_title': shortTitle,
    if (homeCue != null) 'home_cue': homeCue,
    'summary_line': summaryLine,
    'icon': icon.wireValue,
    'safety_sensitive': safetySensitive,
    if (supportLine != null) 'support_line': supportLine!.toJson(),
    'effective_from': effectiveFrom,
    'effective_to': effectiveTo,
    'last_verified': lastVerified,
    'notice_matcher': noticeMatcher?.toJson(),
    'triage_questions': [for (final q in triageQuestions) q.toJson()],
    'criteria': [for (final c in criteria) c.toJson()],
    if (criterionOverrides != null && criterionOverrides!.isNotEmpty)
      'criterion_overrides': [for (final ov in criterionOverrides!) ov.toJson()],
  };

  RuleWorkflow copyWith({
    String? workflowId,
    NoticeMatcher? noticeMatcher,
    List<TriageQuestion>? triageQuestions,
    List<RuleCriterion>? criteria,
  }) => RuleWorkflow(
    workflowId: workflowId ?? this.workflowId,
    extendsWorkflowId: extendsWorkflowId,
    isAbstract: isAbstract,
    homeOrder: homeOrder,
    domain: domain,
    jurisdiction: jurisdiction,
    jurisdictionLabel: jurisdictionLabel,
    slug: slug,
    title: title,
    shortTitle: shortTitle,
    homeCue: homeCue,
    summaryLine: summaryLine,
    icon: icon,
    safetySensitive: safetySensitive,
    supportLine: supportLine,
    effectiveFrom: effectiveFrom,
    effectiveTo: effectiveTo,
    lastVerified: lastVerified,
    noticeMatcher: noticeMatcher ?? this.noticeMatcher,
    triageQuestions: triageQuestions ?? this.triageQuestions,
    criteria: criteria ?? this.criteria,
    criterionOverrides: criterionOverrides,
  );
}
