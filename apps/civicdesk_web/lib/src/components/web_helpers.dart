import 'dart:convert';

import 'package:civicdesk_core/civicdesk_core.dart';

/// Disallowed Schema.org `@type` values that conflict with CivicDesk's
/// independent, non-government, non-legal-advice disclaimer.
const Set<String> disallowedJsonLdTypes = {
  'GovernmentService',
  'GovernmentOrganization',
  'LegalService',
};

/// Serializes a JSON-LD map into strict JSON safe for embedding inside
/// `<script type="application/ld+json">` (escaping `<`, `>`, `&`, and line
/// separators so `</script>` breakout is impossible).
String encodeSafeJsonLd(Map<String, Object?> payload) {
  final type = payload['@type'];
  if (type is String && disallowedJsonLdTypes.contains(type)) {
    throw ArgumentError.value(
      type,
      'payload["@type"]',
      'Disallowed JSON-LD @type for CivicDesk',
    );
  }
  return jsonEncode(payload)
      .replaceAll('<', r'\u003c')
      .replaceAll('>', r'\u003e')
      .replaceAll('&', r'\u0026')
      .replaceAll('\u2028', r'\u2028')
      .replaceAll('\u2029', r'\u2029');
}

class const AssetPaths({
  required final String cssHref,
  required final String themeInitJsHref,
  required final String jsHref,
  final String? vaultPacketJsHref,
  final String? buildStamp,
}) {
  AssetPaths withBuildStamp(String stamp) => AssetPaths(
    cssHref: cssHref,
    themeInitJsHref: themeInitJsHref,
    jsHref: jsHref,
    vaultPacketJsHref: vaultPacketJsHref,
    buildStamp: stamp,
  );
}

class const StateRoutePaths({
  required final String topicsHref,
  required final String bridgesHref,
  required final String helpersHref,
  required final String flyerHref,
}) {
  static const StateRoutePaths singleStateRoot = StateRoutePaths(
    topicsHref: '/',
    bridgesHref: '/bridges/',
    helpersHref: '/helpers/',
    flyerHref: '/helpers/flyer/',
  );

  factory StateRoutePaths.forPrefix(String prefix) => StateRoutePaths(
    topicsHref: '/$prefix/',
    bridgesHref: '/$prefix/bridges/',
    helpersHref: '/$prefix/helpers/',
    flyerHref: '/$prefix/helpers/flyer/',
  );
}

class const AnswerChip({
  required final String label,
  required final String editHref,
});

class const SafetyPassBranch({
  required final String headingLabel,
  required final String summaryLabel,
  required final String passId,
  required final EvaluationResult evaluation,
  final List<String> scenarioChips = const [],
  final Map<String, String> answers = const {},
  final List<FormDefinition> forms = const [],
});

enum NavKey { topics, bridges, open, about, none }

final RegExp _stateBridgesRe = RegExp(r'^/(?:or|wa|ut)/bridges(?:/|$)');
final RegExp _stateHelpersRe = RegExp(r'^/(?:or|wa|ut)/helpers(?:/|$)');
final RegExp _stateTopicsRe = RegExp(r'^/(?:or|wa|ut)(?:/|$)');

NavKey navKeyForRoute(String routePath) {
  if (routePath.startsWith('/bridges/') || _stateBridgesRe.hasMatch(routePath)) {
    return NavKey.bridges;
  }
  if (routePath.startsWith('/helpers/') || _stateHelpersRe.hasMatch(routePath)) {
    return NavKey.none;
  }
  if (routePath == '/' || _stateTopicsRe.hasMatch(routePath)) {
    return NavKey.topics;
  }
  if (routePath.startsWith('/open/')) return NavKey.open;
  if (routePath.startsWith('/about/')) return NavKey.about;
  return NavKey.none;
}

String sourceHostLabel(String urlStr) {
  try {
    final host = Uri.parse(urlStr).host.toLowerCase();
    if (host.contains('oregonlegislature.gov')) return 'Oregon Legislature';
    if (host.contains('sos.state.or.us')) return 'Oregon Admin. Rules';
    if (host.contains('courts.oregon.gov')) return 'Oregon Courts';
    if (host.contains('oregon.gov')) return 'Oregon.gov';
    if (host.contains('leg.wa.gov')) return 'Washington Legislature';
    if (host.contains('courts.wa.gov')) return 'Washington Courts';
    if (host.contains('wa.gov') || host.contains('wahealthplanfinder.org')) {
      return 'WA.gov';
    }
    if (host.contains('le.utah.gov')) return 'Utah Legislature';
    if (host.contains('utcourts.gov')) return 'Utah Courts';
    if (host.contains('utah.gov')) return 'Utah.gov';
    if (host.contains('ecfr.gov')) return 'eCFR';
    if (host.contains('uscode.house.gov')) return 'U.S. Code';
    if (host.contains('federalregister.gov')) return 'Federal Register';
    if (host.contains('ssa.gov')) return 'Social Security';
    if (host.contains('hud.gov')) return 'HUD.gov';
    return host.replaceFirst(RegExp(r'^www\.'), '');
  } catch (_) {
    return 'Official source';
  }
}

String buildMismatchUrl({
  required String routePath,
  String? workflowId,
  String? citation,
  bool safetySensitive = false,
  SiteStewardConfig steward = JurisdictionRegistry.steward,
}) {
  final cleanSlug = routePath == '/'
      ? 'home'
      : routePath.replaceAll(RegExp(r'^/+|/+$'), '');
  final canonicalId = workflowId ?? cleanSlug;
  final params = safetySensitive
      ? const <String, String>{'template': 'rule-mismatch.yml'}
      : <String, String>{
          'template': 'rule-mismatch.yml',
          'title': 'Rule mismatch: $canonicalId',
          'workflow': workflowId ?? routePath,
          'citation': ?citation,
        };
  return Uri.parse(
    '${steward.repoUrl}/issues/new',
  ).replace(queryParameters: params).toString();
}

String buildEmailMismatchUrl({
  required String routePath,
  String? workflowId,
  String? citation,
  bool safetySensitive = false,
  SiteStewardConfig steward = JurisdictionRegistry.steward,
}) {
  if (safetySensitive) {
    const subject = 'CivicDesk rule error (no personal details)';
    const body =
        'Reminder: Never include your name, case number, address, or personal details. Verified rule fixes are logged publicly.\n\n'
        'What did the agency, landlord, or court ask for or say?';
    return 'mailto:${steward.stewardEmail}?subject=${Uri.encodeComponent(subject)}&body=${Uri.encodeComponent(body)}';
  }
  final subject = workflowId != null
      ? 'CivicDesk rule error: $workflowId'
      : 'CivicDesk rule error: $routePath';
  final bodyLines = <String>[
    'Page: ${steward.siteOrigin}$routePath',
    if (citation != null) 'Rule cited: $citation',
    '',
    'Reminder: Never include your name, case number, address, or personal details. Verified rule fixes are logged publicly.',
    '',
    'What did the agency, landlord, or court ask for or say?',
  ];
  final body = bodyLines.join('\n');
  return 'mailto:${steward.stewardEmail}?subject=${Uri.encodeComponent(subject)}&body=${Uri.encodeComponent(body)}';
}

/// Replaces ASCII hyphens with non-breaking hyphens (`U+2011`) for phone numbers.
String nonBreakingHyphens(String input) => input.replaceAll('-', '\u2011');
