/// Jurisdictions supported by CivicDesk route cards.
enum CivicState {
  ut(code: 'ut', name: 'Utah', isPilotOpen: true),
  id(code: 'id', name: 'Idaho', isPilotOpen: false),
  mt(code: 'mt', name: 'Montana', isPilotOpen: false),
  wy(code: 'wy', name: 'Wyoming', isPilotOpen: false),
  us(code: 'us', name: 'United States', isPilotOpen: true),
  other(code: 'other', name: 'Another state', isPilotOpen: false);

  const CivicState({
    required this.code,
    required this.name,
    required this.isPilotOpen,
  });

  final String code;
  final String name;
  final bool isPilotOpen;

  /// Looks up a [CivicState] from its code (`ut`, `id`, `mt`, `wy`, `us`, `other`).
  static CivicState? tryParse(String raw) {
    final normalized = raw.trim().toLowerCase();
    for (final state in CivicState.values) {
      if (state.code == normalized) {
        return state;
      }
    }
    return null;
  }
}

/// Canonical government service steps modeled in CivicDesk.
enum CivicServiceId {
  courtNameChange(id: 'legal_name', label: 'Court name change'),
  divorceNameRestore(
    id: 'divorce_restore',
    label: 'Divorce decree name update',
  ),
  minorNameChange(id: 'minor_name', label: 'Minor name change'),
  socialSecurityUpdate(id: 'social_security', label: 'Social Security record'),
  driverLicenseUpdate(id: 'license', label: 'Driver license or state ID'),
  birthCertificateAmendment(
    id: 'birth_certificate',
    label: 'Birth certificate',
  ),
  passportUpdate(id: 'passport', label: 'United States passport'),
  protectiveOrderSafety(
    id: 'protective_order',
    label: 'Safety and protective order',
  ),
  crisisSupport(id: 'crisis_support', label: 'Mental health crisis support');

  const CivicServiceId({required this.id, required this.label});

  final String id;
  final String label;

  /// Looks up a [CivicServiceId] by serialized string ID.
  static CivicServiceId? tryParse(String raw) {
    final normalized = raw.trim().toLowerCase();
    for (final service in CivicServiceId.values) {
      if (service.id == normalized) {
        return service;
      }
    }
    return null;
  }
}

/// Supported visitor communication channels listed on a route card.
enum ContactChannelType {
  voice('voice'),
  sms('sms'),
  tty('tty'),
  webchat('webchat'),
  web('web'),
  email('email'),
  onlineFiling('online_filing'),
  inPerson('in_person'),
  mail('mail');

  const ContactChannelType(this.id);
  final String id;

  static ContactChannelType parse(String raw) {
    for (final type in ContactChannelType.values) {
      if (type.id == raw) {
        return type;
      }
    }
    throw FormatException('Unknown contact channel type: $raw');
  }
}

/// Lifecycle status of a route card.
enum CardStatus {
  verified('verified'),
  preview('preview'),
  pendingCourtRuling('pending_court_ruling');

  const CardStatus(this.id);
  final String id;

  static CardStatus parse(String raw) {
    for (final status in CardStatus.values) {
      if (status.id == raw) {
        return status;
      }
    }
    throw FormatException('Unknown card status: $raw');
  }
}

/// Prerequisite dependencies ordered ahead of downstream errands.
enum PrerequisiteId {
  courtOrder('court_order'),
  divorceDecree('divorce_decree'),
  marriageCertificate('marriage_certificate'),
  socialSecurityUpdated('social_security_updated');

  const PrerequisiteId(this.id);
  final String id;

  static PrerequisiteId parse(String raw) {
    for (final item in PrerequisiteId.values) {
      if (item.id == raw) {
        return item;
      }
    }
    throw FormatException('Unknown prerequisite id: $raw');
  }
}
