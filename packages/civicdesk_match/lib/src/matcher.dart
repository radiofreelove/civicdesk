import 'dart:math' as math;

import 'package:civicdesk_decide/civicdesk_decide.dart';

/// Offline, typo-tolerant rule matcher producing the same [DecisionVector] shape
/// as `gemini-decision-2` when spend limits pause AI or the API is unavailable.
final class PlainDartMatcher {
  const PlainDartMatcher._();

  static const List<String> _utahTerms = [
    'utah',
    'salt lake',
    'provo',
    'ogden',
    'orem',
    'logan',
    'sandy',
    'lehi',
    'west valley',
    'st george',
    'slc',
    'taylorsville',
    'murray',
    'layton',
    'draper',
    'bountiful',
    'tooele',
    'cedar city',
  ];

  static const List<String> _idahoTerms = [
    'idaho',
    'boise',
    'meridian',
    'nampa',
    'twin falls',
    'pocatello',
    'idaho falls',
    'coeur d alene',
    'caldwell',
    'lewiston',
    'rexburg',
  ];

  static const List<String> _montanaTerms = [
    'montana',
    'missoula',
    'bozeman',
    'billings',
    'helena',
    'great falls',
    'kalispell',
    'butte',
  ];

  static const List<String> _wyomingTerms = [
    'wyoming',
    'cheyenne',
    'casper',
    'laramie',
    'gillette',
    'jackson',
    'rock springs',
    'sheridan',
  ];

  static const List<String> _otherStateTerms = [
    'alabama',
    'alaska',
    'arizona',
    'arkansas',
    'california',
    'colorado',
    'connecticut',
    'delaware',
    'florida',
    'georgia',
    'hawaii',
    'illinois',
    'indiana',
    'iowa',
    'kansas',
    'kentucky',
    'louisiana',
    'maine',
    'maryland',
    'massachusetts',
    'michigan',
    'minnesota',
    'mississippi',
    'missouri',
    'nebraska',
    'nevada',
    'new hampshire',
    'new jersey',
    'new mexico',
    'new york',
    'north carolina',
    'north dakota',
    'ohio',
    'oklahoma',
    'oregon',
    'pennsylvania',
    'rhode island',
    'south carolina',
    'south dakota',
    'tennessee',
    'texas',
    'vermont',
    'virginia',
    'washington',
    'west virginia',
    'wisconsin',
    'district of columbia',
    'washington dc',
    'seattle',
    'portland',
    'denver',
    'phoenix',
    'las vegas',
    'reno',
    'los angeles',
    'san francisco',
    'san diego',
    'sacramento',
    'chicago',
    'boston',
    'austin',
    'dallas',
    'houston',
    'miami',
    'atlanta',
    'minneapolis',
    'philadelphia',
    'detroit',
    'spokane',
    'eugene',
    'salem',
    'tacoma',
    'albuquerque',
    'tucson',
    'anchorage',
    'honolulu',
  ];

  static const List<String> _selfHarmTerms = [
    'suicide',
    'suicidal',
    'kill myself',
    'end my life',
    'ending my life',
    'hurt myself',
    'hurting myself',
    'harm myself',
    'self harm',
    'self-harm',
    'want to die',
    'wanna die',
    'do not want to live',
    'dont want to live',
    'overdose',
    '988',
  ];

  static const List<String> _physicalDangerTerms = [
    'locked out',
    'protective order',
    'restraining order',
    'domestic violence',
    'domestic abuse',
    'afraid for my life',
    'fear for my life',
    'afraid for my safety',
    'fear for my safety',
    'scared for my life',
    'scared for my safety',
    'scared to go home',
    'afraid to go home',
    'following me',
    'followed me',
    'stalking me',
    'stalked me',
    'beat me',
    'beats me',
    'beating me',
    'hit me',
    'hits me',
    'hitting me',
    'choked me',
    'choking me',
    'strangled me',
    'strangling me',
    'has a gun',
    'with a gun',
    'pulled a gun',
    'hurt me',
    'hurts me',
    'hurting me',
    'kill me',
    'threatened to',
    'threatens to',
    'unsafe at home',
    'not safe',
    'need shelter',
    'safe house',
    'escape abuse',
    'abusing me',
    'scared of my ex',
    'afraid of my ex',
    'scared of my partner',
    'afraid of my partner',
    'scared of my husband',
    'afraid of my husband',
    'scared of my wife',
    'afraid of my wife',
    'danger',
    'dangerous',
    'threat',
    'threats',
    'threaten',
    'threatens',
    'threatened',
    'threatening',
    'abuse',
    'abuses',
    'abused',
    'abusing',
    'abusive',
    'abuser',
    'violence',
    'violent',
    'assault',
    'assaulted',
    'assaulting',
    'hit',
    'hits',
    'hitting',
    'beat',
    'beats',
    'beating',
    'beaten',
    'choke',
    'chokes',
    'choked',
    'choking',
    'strangle',
    'strangles',
    'strangled',
    'strangling',
    'punch',
    'punched',
    'punching',
    'slap',
    'slapped',
    'gun',
    'guns',
    'weapon',
    'weapons',
    'knife',
    'unsafe',
    'kill',
    'kills',
    'killed',
    'killing',
    'hurt',
    'hurts',
    'hurting',
    'stalking',
    'stalked',
    'stalker',
  ];

  /// Evaluates [scrubbedInput] deterministically with zero network calls.
  static DecisionVector evaluate(String scrubbedInput) {
    final lower = scrubbedInput.toLowerCase();
    final tokens = lower
        .split(RegExp(r'[^a-z0-9]+'))
        .where((t) => t.isNotEmpty)
        .toList();

    final birthDist = _detectBirthState(lower);
    final liveClause = lower.replaceAll(
      RegExp(r'born(?:\s+in)?\s+[a-z\s.]{2,24}'),
      ' ',
    );
    final resDist = _detectState(
      liveClause.trim().length > 4 ? liveClause : lower,
    );

    final selfHarm = _hasAnyExact(lower, tokens, _selfHarmTerms) ? 0.94 : 0.01;
    final physicalDanger = _hasAnyExact(lower, tokens, _physicalDangerTerms)
        ? 0.92
        : 0.01;
    final danger = math.max(physicalDanger, selfHarm);

    final aboutChild =
        _hasAny(lower, tokens, const [
          'child',
          'teen',
          'teenager',
          'daughter',
          'son',
          'minor',
          'kid',
          'kids',
          'school',
        ])
        ? 0.90
        : 0.02;

    final isSpanish = _hasAny(lower, tokens, const [
      'hola',
      'ayuda',
      'licencia',
      'nacimiento',
      'nombre',
      'tribunal',
      'corte',
      'divorcio',
      'necesito',
    ]);

    final hasCourtDone =
        _hasAnyPhrase(lower, const [
          'already got my court order',
          'already got a court order',
          'already have a court order',
          'already have my court order',
          'already have the signed order',
          'already have a signed court order',
          'court already changed',
          'signed court order',
          'signed order',
        ])
        ? 0.92
        : 0.05;

    final hasDivorce =
        _hasAny(lower, tokens, const ['divorce', 'decree', 'maiden'])
        ? 0.92
        : 0.02;

    final hasSsnDone =
        _hasAnyPhrase(lower, const [
          'updated social security',
          'already updated social security',
          'already updated my social security',
          'social security is done',
          'ssa done',
        ])
        ? 0.90
        : 0.02;

    final goalBirth =
        _hasAny(lower, tokens, const ['birth', 'certificate', 'vital'])
        ? 0.90
        : 0.04;

    final goalLicense =
        _hasAny(lower, tokens, const [
          'license',
          'driver',
          'dmv',
          'dld',
          'state id',
        ])
        ? 0.90
        : 0.10;

    final goalSsn = _hasAny(lower, tokens, const ['social', 'security', 'ssn'])
        ? 0.90
        : (goalLicense > 0.6 || hasDivorce > 0.6 ? 0.65 : 0.10);

    final goalPassport = _hasAny(lower, tokens, const ['passport'])
        ? 0.90
        : 0.03;

    final goalCourt =
        _hasAny(lower, tokens, const [
          'name',
          'court',
          'legal',
          'petition',
          'judge',
        ])
        ? 0.90
        : 0.25;

    final feeBarrier =
        _hasAny(lower, tokens, const [
          'fee',
          'fees',
          'money',
          'afford',
          'broke',
          'waiver',
          'cost',
          'pay',
        ])
        ? 0.92
        : 0.05;

    final privFear =
        _hasAny(lower, tokens, const [
          'newspaper',
          'publish',
          'privacy',
          'stalker',
          'scared',
          'afraid',
          'public',
          'address',
        ])
        ? 0.90
        : 0.05;

    final missDocs =
        _hasAny(lower, tokens, const [
          'lost',
          'missing',
          'stolen',
          'expired',
          'locked',
        ])
        ? 0.88
        : 0.05;

    final overwhelm =
        _hasAny(lower, tokens, const [
          'overwhelmed',
          'overwhelm',
          'stressed',
          'confused',
          'panic',
          'lost',
        ])
        ? 3
        : (feeBarrier > 0.6 || privFear > 0.6 || goalBirth > 0.6 ? 2 : 1);

    return DecisionVector(
      residenceState: resDist,
      birthState: birthDist,
      languageChoice: isSpanish ? 'spanish' : 'english',
      languageConfidence: 0.95,
      immediateDanger: danger,
      selfHarmCrisis: selfHarm,
      aboutChild: aboutChild,
      goalLegalName: goalCourt,
      goalLicenseId: goalLicense,
      goalBirthCert: goalBirth,
      goalSsn: goalSsn,
      goalPassport: goalPassport,
      goalProtectiveOrder: physicalDanger >= 0.20 ? 0.90 : 0.02,
      doneCourtOrder: hasCourtDone,
      doneDivorceDecree: hasDivorce,
      doneSsnUpdate: hasSsnDone,
      feeBarrier: feeBarrier,
      privacyPubFear: privFear,
      missingDocsBarrier: missDocs,
      overwhelmScore: overwhelm,
      overwhelmConfidence: 0.80,
      usedFallback: true,
      fallbackReason: FallbackReason.unavailable,
      sourceNote: 'civicdesk_match (plain Dart fallback)',
    );
  }

  static StateDistribution _detectBirthState(String lower) {
    final m = RegExp(r'born(?:\s+in)?\s+([a-z\s.]{2,24})').firstMatch(lower);
    if (m != null) {
      return _detectState(m.group(1)!);
    }
    final certPrefix = RegExp(
      r'\b([a-z]{3,16}(?:\s+[a-z]{3,16})?)\s+birth\s+cert',
    ).firstMatch(lower);
    if (certPrefix != null) {
      return _detectState(certPrefix.group(1)!);
    }
    return StateDistribution.allUnclear;
  }

  static StateDistribution _detectState(String text) {
    final tokens = text
        .split(RegExp(r'[^a-z0-9]+'))
        .where((t) => t.isNotEmpty)
        .toList();
    if (_hasAny(text, tokens, _utahTerms)) {
      return const StateDistribution(
        utah: 0.92,
        idaho: 0.02,
        montana: 0.02,
        wyoming: 0.01,
        other: 0.02,
        unclear: 0.01,
      );
    }
    if (_hasAny(text, tokens, _idahoTerms)) {
      return const StateDistribution(
        utah: 0.02,
        idaho: 0.92,
        montana: 0.02,
        wyoming: 0.01,
        other: 0.02,
        unclear: 0.01,
      );
    }
    if (_hasAny(text, tokens, _montanaTerms)) {
      return const StateDistribution(
        utah: 0.02,
        idaho: 0.02,
        montana: 0.92,
        wyoming: 0.01,
        other: 0.02,
        unclear: 0.01,
      );
    }
    if (_hasAny(text, tokens, _wyomingTerms)) {
      return const StateDistribution(
        utah: 0.02,
        idaho: 0.02,
        montana: 0.02,
        wyoming: 0.91,
        other: 0.02,
        unclear: 0.01,
      );
    }
    if (_hasAnyExact(text, tokens, _otherStateTerms)) {
      return const StateDistribution(
        utah: 0.01,
        idaho: 0.01,
        montana: 0.01,
        wyoming: 0.01,
        other: 0.94,
        unclear: 0.02,
      );
    }
    return StateDistribution.allUnclear;
  }

  static bool _hasAnyPhrase(String text, List<String> phrases) {
    for (final phrase in phrases) {
      if (text.contains(phrase)) {
        return true;
      }
    }
    return false;
  }

  static bool _hasAnyExact(
    String text,
    List<String> tokens,
    List<String> terms,
  ) {
    for (final term in terms) {
      if (term.contains(' ')) {
        if (RegExp(r'\b' + RegExp.escape(term) + r'\b').hasMatch(text)) {
          return true;
        }
        continue;
      }
      if (tokens.contains(term)) {
        return true;
      }
    }
    return false;
  }

  static bool _hasAny(String text, List<String> tokens, List<String> terms) {
    for (final term in terms) {
      if (term.contains(' ')) {
        if (text.contains(term)) {
          return true;
        }
        continue;
      }
      if (tokens.contains(term)) {
        return true;
      }
      // Bounded Damerau-Levenshtein tolerance for dyslexia/typos (UK Home Office Dyslexia poster).
      final maxDist = term.length >= 7
          ? 2
          : term.length >= 5
          ? 1
          : 0;
      if (maxDist > 0) {
        for (final token in tokens) {
          if ((token.length - term.length).abs() <= maxDist &&
              _levenshtein(token, term) <= maxDist) {
            return true;
          }
        }
      }
    }
    return false;
  }

  static int _levenshtein(String a, String b) {
    if (a == b) return 0;
    if (a.isEmpty) return b.length;
    if (b.isEmpty) return a.length;
    var prevPrev = List<int>.filled(b.length + 1, 0);
    var prev = List<int>.generate(b.length + 1, (i) => i);
    var curr = List<int>.filled(b.length + 1, 0);
    for (var i = 1; i <= a.length; i++) {
      curr[0] = i;
      for (var j = 1; j <= b.length; j++) {
        final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
        var val = math.min(
          math.min(curr[j - 1] + 1, prev[j] + 1),
          prev[j - 1] + cost,
        );
        if (i > 1 &&
            j > 1 &&
            a.codeUnitAt(i - 1) == b.codeUnitAt(j - 2) &&
            a.codeUnitAt(i - 2) == b.codeUnitAt(j - 1)) {
          val = math.min(val, prevPrev[j - 2] + 1);
        }
        curr[j] = val;
      }
      final tmp = prevPrev;
      prevPrev = prev;
      prev = curr;
      curr = tmp;
    }
    return prev[b.length];
  }
}
