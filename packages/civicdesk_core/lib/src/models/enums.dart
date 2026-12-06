/// Core domain enumerations for CivicDesk rules, UI affordances, and theming.
library;

enum DecisionMode {
  ruleBound(
    'rule_bound',
    'Set by law',
    'book',
    'Applies if you meet rules.',
    'Applies when you meet the listed legal requirements.',
  ),
  judgmentBound(
    'judgment_bound',
    'Case-by-case',
    'badge',
    'Judge or worker decides.',
    'A judge or agency worker reviews your request and decides.',
  ),
  inCourt(
    'in_court',
    'Challenged in court',
    'gavel',
    'Active lawsuit affects rule.',
    'An active court case pauses or limits part of this rule.',
  ),
  localVaries(
    'local_varies',
    'Varies locally',
    'compass',
    'Depends on local office.',
    'Depends on county policy, housing authority plan, or local funding.',
  );

  const DecisionMode(
    this.wireValue,
    this.label,
    this.iconName,
    this.shortMeaning,
    this.meaning,
  );

  final String wireValue;
  final String label;
  final String iconName;
  final String shortMeaning;
  final String meaning;

  static const String mixedHeaderLabel = 'Mixed rule types';

  static const List<DecisionMode> priorityOrder = [
    DecisionMode.inCourt,
    DecisionMode.judgmentBound,
    DecisionMode.localVaries,
    DecisionMode.ruleBound,
  ];

  static String mixedSublineFor(Iterable<DecisionMode> modes) {
    final present = modes.toSet();
    if (present.isEmpty) return '';
    final ordered = [
      for (final m in priorityOrder)
        if (present.contains(m)) m,
    ];
    if (ordered.length == 1) return ordered.first.shortMeaning;
    return 'Steps below: ${ordered.map((m) => m.label).join(' \u00B7 ')}.';
  }

  static DecisionMode fromWire(String value) => switch (value) {
    'rule_bound' => DecisionMode.ruleBound,
    'judgment_bound' => DecisionMode.judgmentBound,
    'in_court' => DecisionMode.inCourt,
    'local_varies' => DecisionMode.localVaries,
    _ => throw FormatException('Unknown decision_mode: "$value"'),
  };
}

enum AuthorityLayer {
  statute('statute', 'Statute'),
  regulation('regulation', 'Agency regulation'),
  guidance('guidance', 'Agency guidance'),
  stateOption('state_option', 'State choice'),
  localMemo('local_memo', 'Local policy'),
  courtOrder('court_order', 'Court order'),
  practiceObserved('practice_observed', 'Observed practice');

  const AuthorityLayer(this.wireValue, this.label);

  final String wireValue;
  final String label;

  static AuthorityLayer fromWire(String value) => switch (value) {
    'statute' => AuthorityLayer.statute,
    'regulation' => AuthorityLayer.regulation,
    'guidance' => AuthorityLayer.guidance,
    'state_option' => AuthorityLayer.stateOption,
    'local_memo' => AuthorityLayer.localMemo,
    'court_order' => AuthorityLayer.courtOrder,
    'practice_observed' => AuthorityLayer.practiceObserved,
    _ => throw FormatException('Unknown authority_layer: "$value"'),
  };
}

enum DomainId {
  benefits('benefits'),
  rentersHousing('renters_housing'),
  familyLaw('family_law'),
  courtsAndRecords('courts_and_records'),
  publicRecords('public_records'),
  disaster('disaster');

  const DomainId(this.wireValue);

  final String wireValue;

  static DomainId fromWire(String value) => switch (value) {
    'benefits' => DomainId.benefits,
    'renters_housing' => DomainId.rentersHousing,
    'family_law' => DomainId.familyLaw,
    'courts_and_records' => DomainId.courtsAndRecords,
    'public_records' => DomainId.publicRecords,
    'disaster' => DomainId.disaster,
    _ => throw FormatException('Unknown domain: "$value"'),
  };
}

enum IconName {
  health('health'),
  home('home'),
  idCard('id_card'),
  scale('scale'),
  document('document'),
  calendar('calendar'),
  shield('shield'),
  key('key'),
  check('check'),
  alert('alert'),
  pin('pin'),
  mail('mail'),
  phone('phone'),
  globe('globe'),
  building('building'),
  spark('spark'),
  book('book'),
  badge('badge'),
  gavel('gavel'),
  compass('compass'),
  clock('clock'),
  printer('printer'),
  help('help'),
  externalLink('external');

  const IconName(this.wireValue);

  final String wireValue;

  static IconName fromWire(String value) => switch (value) {
    'health' => IconName.health,
    'home' => IconName.home,
    'id_card' => IconName.idCard,
    'scale' => IconName.scale,
    'document' => IconName.document,
    'calendar' => IconName.calendar,
    'shield' => IconName.shield,
    'key' => IconName.key,
    'check' => IconName.check,
    'alert' => IconName.alert,
    'pin' => IconName.pin,
    'mail' => IconName.mail,
    'phone' => IconName.phone,
    'globe' => IconName.globe,
    'building' => IconName.building,
    'spark' => IconName.spark,
    'book' => IconName.book,
    'badge' => IconName.badge,
    'gavel' => IconName.gavel,
    'compass' => IconName.compass,
    'clock' => IconName.clock,
    'printer' => IconName.printer,
    'help' => IconName.help,
    'external' => IconName.externalLink,
    _ => throw FormatException('Unknown icon: "$value"'),
  };
}

enum ChannelId {
  online('online', 'Online', 'globe'),
  phone711('phone_711', 'Phone/711', 'phone'),
  mail('mail', 'Mail', 'mail'),
  inPerson('in_person', 'In person', 'building');

  const ChannelId(this.wireValue, this.label, this.iconName);

  final String wireValue;
  final String label;
  final String iconName;

  static ChannelId fromWire(String value) => switch (value) {
    'online' => ChannelId.online,
    'phone_711' => ChannelId.phone711,
    'mail' => ChannelId.mail,
    'in_person' => ChannelId.inPerson,
    _ => throw FormatException('Unknown channel: "$value"'),
  };
}

enum ProofToken {
  medicaid('medicaid', 'OHP / Medicaid'),
  snap('snap', 'SNAP (food)'),
  tanf('tanf', 'TANF'),
  ssi('ssi', 'SSI'),
  wic('wic', 'WIC'),
  liheap('liheap', 'LIHEAP (heat)'),
  msp('msp', 'Medicare Savings (MSP)'),
  protectiveOrder('protective_order', 'Protective order (FAPA)');

  const ProofToken(this.wireValue, this.label);

  final String wireValue;
  final String label;

  /// Returns a jurisdiction-appropriate filter label without Oregon-only leaks.
  String labelForJurisdiction(String? jurisdictionCode) =>
      switch ((this, jurisdictionCode)) {
        (ProofToken.medicaid, 'us-or') => 'OHP / Medicaid',
        (ProofToken.medicaid, 'us-wa') => 'Apple Health / Medicaid',
        (ProofToken.medicaid, 'us-ut') => 'Utah Medicaid',
        (ProofToken.medicaid, _) => 'Medicaid',
        (ProofToken.protectiveOrder, 'us-or') => 'Protective order (FAPA)',
        (ProofToken.protectiveOrder, 'us-wa') => 'Protection order (RCW 7.105)',
        (ProofToken.protectiveOrder, _) => 'Protective order',
        _ => label,
      };

  static const List<ProofToken> displayOrder = [
    ProofToken.medicaid,
    ProofToken.snap,
    ProofToken.tanf,
    ProofToken.ssi,
    ProofToken.wic,
    ProofToken.liheap,
    ProofToken.msp,
    ProofToken.protectiveOrder,
  ];

  static ProofToken fromWire(String value) => switch (value) {
    'medicaid' => ProofToken.medicaid,
    'snap' => ProofToken.snap,
    'tanf' => ProofToken.tanf,
    'ssi' => ProofToken.ssi,
    'wic' => ProofToken.wic,
    'liheap' => ProofToken.liheap,
    'msp' => ProofToken.msp,
    'protective_order' => ProofToken.protectiveOrder,
    _ => throw FormatException('Unknown proof token: "$value"'),
  };
}

enum ClockTrigger {
  noticeDate('notice_date', 'Notice date'),
  serviceDate('service_date', 'Date served'),
  filingDate('filing_date', 'Filing date'),
  keyReturn('key_return', 'Key return date'),
  effectiveDate('effective_date', 'Effective date'),
  renewalCycle('renewal_cycle', 'Renewal cycle');

  const ClockTrigger(this.wireValue, this.baseDateLabel);

  final String wireValue;
  final String baseDateLabel;

  static ClockTrigger fromWire(String value) => switch (value) {
    'notice_date' => ClockTrigger.noticeDate,
    'service_date' => ClockTrigger.serviceDate,
    'filing_date' => ClockTrigger.filingDate,
    'key_return' => ClockTrigger.keyReturn,
    'effective_date' => ClockTrigger.effectiveDate,
    'renewal_cycle' => ClockTrigger.renewalCycle,
    _ => throw FormatException('Unknown clock trigger: "$value"'),
  };
}

/// How a [RuleClock] counts days.
///
/// - [calendar]: consecutive calendar days with no roll-forward (ORS Ch. 90
///   landlord-tenant notices, ORS 90.160(1)).
/// - [calendarCourt]: consecutive calendar days rolling a final Saturday,
///   Sunday, or legal holiday to the next court day (ORS 174.120; ORCP 10 A).
///   For Oregon ORCP 10 A periods under 7 days, intermediate Saturdays,
///   Sundays, and ORS 187.010 legal holidays are excluded.
/// - [calendarBeforeCourt]: consecutive calendar days; if the final day lands
///   on a Saturday, Sunday, or legal holiday, extends through 11:59 p.m. on
///   the day immediately preceding the next judicial day (ORS 105.159(1)(b)).
/// - [business]: weekdays only.
/// - [judicial]: weekdays excluding statutory holidays.
enum ClockUnit {
  calendar('calendar'),
  calendarCourt('calendar_court'),
  calendarBeforeCourt('calendar_before_court'),
  business('business'),
  judicial('judicial');

  const ClockUnit(this.wireValue);

  final String wireValue;

  static ClockUnit fromWire(String value) => switch (value) {
    'calendar' => ClockUnit.calendar,
    'calendar_court' => ClockUnit.calendarCourt,
    'calendar_before_court' => ClockUnit.calendarBeforeCourt,
    'business' => ClockUnit.business,
    'judicial' => ClockUnit.judicial,
    _ => throw FormatException('Unknown clock unit: "$value"'),
  };
}

enum FactVolatility {
  permanent('permanent'),
  pointInTime('point_in_time');

  const FactVolatility(this.wireValue);

  final String wireValue;

  String get displayLabel => switch (this) {
    FactVolatility.permanent => 'Permanent record (does not expire)',
    FactVolatility.pointInTime =>
      'Point in time (can change; may need current proof)',
  };

  static FactVolatility fromWire(String value) => switch (value) {
    'permanent' => FactVolatility.permanent,
    'point_in_time' => FactVolatility.pointInTime,
    _ => throw FormatException('Unknown fact volatility: "$value"'),
  };
}

enum ThemePreference {
  system('system', 'System'),
  solarAuto('solar', 'Solar Auto'),
  light('light', 'Light'),
  dark('dark', 'Dark');

  const ThemePreference(this.wireValue, this.label);

  final String wireValue;
  final String label;
}

enum FormTargetType {
  officialAcroformPdf('official_acroform_pdf', 'Official court/agency PDF packet'),
  printableStatutoryNotice(
    'printable_statutory_notice',
    'Printable statutory notice',
  ),
  portalTransferSheet('portal_transfer_sheet', '1-to-1 portal transfer sheet');

  const FormTargetType(this.wireValue, this.label);

  final String wireValue;
  final String label;

  static FormTargetType fromWire(String value) => switch (value) {
    'official_acroform_pdf' => FormTargetType.officialAcroformPdf,
    'printable_statutory_notice' => FormTargetType.printableStatutoryNotice,
    'portal_transfer_sheet' => FormTargetType.portalTransferSheet,
    _ => throw FormatException('Unknown form target_type: "$value"'),
  };
}

enum FormFieldInputType {
  text('text'),
  date('date'),
  checkbox('checkbox'),
  currency('currency'),
  textarea('textarea');

  const FormFieldInputType(this.wireValue);

  final String wireValue;

  static FormFieldInputType fromWire(String value) => switch (value) {
    'text' => FormFieldInputType.text,
    'date' => FormFieldInputType.date,
    'checkbox' => FormFieldInputType.checkbox,
    'currency' => FormFieldInputType.currency,
    'textarea' => FormFieldInputType.textarea,
    _ => throw FormatException('Unknown form field input_type: "$value"'),
  };
}

enum DriftActorType {
  agency('agency', 'Agency desk'),
  courtClerk('court_clerk', 'Court clerk'),
  landlord('landlord', 'Landlord notice'),
  portal('portal', 'Online portal'),
  federalLitigation('federal_litigation', 'Federal litigation');

  const DriftActorType(this.wireValue, this.label);

  final String wireValue;
  final String label;

  static DriftActorType fromWire(String value) => switch (value) {
    'agency' => DriftActorType.agency,
    'court_clerk' => DriftActorType.courtClerk,
    'landlord' => DriftActorType.landlord,
    'portal' => DriftActorType.portal,
    'federal_litigation' => DriftActorType.federalLitigation,
    _ => throw FormatException('Unknown drift actor_type: "$value"'),
  };
}

enum DriftResolutionStatus {
  resolvedInRules('resolved_in_rules', 'Resolved in open rules'),
  monitoringInCourt('monitoring_in_court', 'In-court / monitored'),
  guidanceUpdated('guidance_updated', 'Agency guidance updated');

  const DriftResolutionStatus(this.wireValue, this.label);

  final String wireValue;
  final String label;

  static DriftResolutionStatus fromWire(String value) => switch (value) {
    'resolved_in_rules' => DriftResolutionStatus.resolvedInRules,
    'monitoring_in_court' => DriftResolutionStatus.monitoringInCourt,
    'guidance_updated' => DriftResolutionStatus.guidanceUpdated,
    _ => throw FormatException('Unknown drift resolution_status: "$value"'),
  };
}
