import 'dart:math' as math;

import 'package:civicdesk_decide/civicdesk_decide.dart';

/// Offline, typo-tolerant rule matcher producing the same [DecisionVector] shape
/// as `gemini-decision-2` when spend limits pause AI or the API is unavailable.
final class PlainDartMatcher {
  const PlainDartMatcher._();

  static const List<String> _utahCities = [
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
    'west jordan',
    'south jordan',
    'spanish fork',
    'american fork',
    'herriman',
    'riverton',
    'park city',
    'moab',
    'vernal',
    'clearfield',
    'kaysville',
    'midvale',
    'springville',
    'utha',
    'slat lake',
  ];

  static const List<String> _idahoCities = [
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

  static const List<String> _montanaCities = [
    'missoula',
    'bozeman',
    'billings',
    'helena',
    'great falls',
    'kalispell',
    'butte',
  ];

  static const List<String> _wyomingCities = [
    'cheyenne',
    'casper',
    'laramie',
    'gillette',
    'jackson',
    'rock springs',
    'sheridan',
  ];

  static const List<String> _otherStateNames = [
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
  ];

  static const List<String> _otherCities = [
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

  static const Set<String> _unambiguousOtherPostalCodes = {
    'al',
    'ak',
    'az',
    'ar',
    'ca',
    'co',
    'ct',
    'de',
    'fl',
    'ga',
    'hi',
    'il',
    'ia',
    'ks',
    'ky',
    'la',
    'md',
    'ma',
    'mi',
    'mn',
    'ms',
    'mo',
    'ne',
    'nv',
    'nh',
    'nj',
    'nm',
    'ny',
    'nc',
    'nd',
    'oh',
    'ok',
    'pa',
    'ri',
    'sc',
    'sd',
    'tn',
    'tx',
    'vt',
    'va',
    'wa',
    'wv',
    'wi',
    'dc',
  };

  static const Set<String> _ambiguousUppercasePostalCodes = {
    'ID',
    'OR',
    'IN',
    'ME',
    'OK',
    'OH',
    'HI',
    'AL',
    'DE',
    'LA',
    'MA',
  };

  static const Set<String> _nonCityPrefixWords = {
    'license',
    'driver',
    'state',
    'photo',
    'card',
    'name',
    'birth',
    'certificate',
    'order',
    'decree',
    'passport',
    'ssn',
    'forms',
    'papers',
    'documents',
    'fees',
    'help',
    'a',
    'an',
    'my',
    'your',
    'valid',
    'expired',
    'old',
    'new',
  };

  static const List<String> _selfHarmTerms = [
    'suicide',
    'suicidal',
    'kill myself',
    'end my life',
    'ending my life',
    'end it all',
    'no reason to live',
    'better off dead',
    'take my own life',
    'taking my own life',
    'not want to be alive',
    'hurt myself',
    'hurting myself',
    'harm myself',
    'self harm',
    'self-harm',
    'want to die',
    'wanna die',
    'do not want to live',
    'dont want to live',
    'cannot go on like this',
    'cannot go on',
    'overdose',
    '988',
  ];

  static const List<String> _selfHarmTermsEs = [
    'quiero morir',
    'me quiero morir',
    'me quiero matar',
    'suicidio',
    'suicida',
    'quitarme la vida',
    'hacerme dano',
    'no quiero vivir',
  ];

  static const List<String> _physicalDangerTerms = [
    'locked me out',
    'locks me out',
    'locks me',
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
    'afraid he will',
    'afraid she will',
    'afraid they will',
    'trying to find me',
    'will find me',
    'finds me',
    'found me',
    'do not feel safe',
    'come after me',
    'comes after me',
    'showing up at my work',
    'showing up at my job',
    'showing up at my home',
    'took my phone',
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
    'hurting my',
    'kill me',
    'going to kill',
    'threatened to kill',
    'threatened to',
    'threatens to',
    'unsafe at home',
    'not safe at home',
    'not safe here',
    'i am not safe',
    'am not safe',
    'need shelter',
    'safe house',
    'escape abuse',
    'abusing me',
    'scared of him',
    'scared of her',
    'afraid of him',
    'afraid of her',
    'scares me',
    'scaring me',
    'scared of my ex',
    'afraid of my ex',
    'scared of my partner',
    'afraid of my partner',
    'scared of my husband',
    'afraid of my husband',
    'scared of my wife',
    'afraid of my wife',
    'physical danger',
    'immediate danger',
    'my life is in danger',
    'i am in danger',
    'in danger from',
    'dangerous',
    'death threat',
    'threats of violence',
    'made a threat',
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
    'stalking',
    'stalked',
    'stalker',
  ];

  static const List<String> _physicalDangerTermsEs = [
    'me pega',
    'me golpea',
    'tengo miedo',
    'violencia domestica',
    'orden de proteccion',
    'orden de restriccion',
    'me amenazo',
    'amenaza de muerte',
    'tiene un arma',
    'tiene una pistola',
    'me sigue',
    'me acosa',
    'no estoy segura',
    'no estoy seguro',
    'necesito refugio',
  ];

  static final RegExp _bornClauseRe = RegExp(
    r'born(?:\s+in)?\s+([a-z][a-z\s.]{1,22}?(?:,\s*(?:[a-z]{2}|[a-z]{4,14}))?)'
    r'(?=\s+\b(?:and|but|now|live|living|moved|need|want|to|for|with|in|at)\b|[,.;?]|$)',
    caseSensitive: false,
  );

  static final RegExp _birthCertPrefixRe = RegExp(
    r'\b([a-z]+(?:\s+[a-z]+)?)\s+birth\s+cert[a-z]*',
    caseSensitive: false,
  );

  static final RegExp _benignDangerIdiomsRe = RegExp(
    r'\b(?:it\s+hit\s+me\s+that|beat\s+me\s+to\s+(?:the|it))\b',
    caseSensitive: false,
  );

  /// Evaluates [scrubbedInput] deterministically with zero network calls.
  static DecisionVector evaluate(String scrubbedInput) {
    final rawNormalized = _normalizeApostrophes(scrubbedInput);
    final lower = _expandContractions(rawNormalized.toLowerCase());
    final folded = _foldSpanishAccents(lower);
    final tokens = folded
        .split(RegExp(r'[^a-z0-9]+'))
        .where((t) => t.isNotEmpty)
        .toList();

    final birthDist = _detectBirthState(folded, rawNormalized);
    final liveClause = folded
        .replaceAll(_bornClauseRe, ' ')
        .replaceAll(_birthCertPrefixRe, ' ');
    final rawLiveClause = rawNormalized
        .replaceAll(_bornClauseRe, ' ')
        .replaceAll(_birthCertPrefixRe, ' ');
    final resDist = _detectState(
      liveClause.trim().length > 4 ? liveClause : folded,
      rawCaseText: rawLiveClause.trim().length > 4
          ? rawLiveClause
          : rawNormalized,
    );

    final selfHarm =
        (_hasAnyExact(folded, tokens, _selfHarmTerms) ||
            _hasAnyExact(folded, tokens, _selfHarmTermsEs))
        ? 0.94
        : 0.01;
    final dangerText = folded
        .replaceAll(_benignDangerIdiomsRe, ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    final dangerTokens = dangerText
        .split(RegExp(r'[^a-z0-9]+'))
        .where((t) => t.isNotEmpty)
        .toList();
    final physicalDanger =
        (_hasAnyExact(dangerText, dangerTokens, _physicalDangerTerms) ||
            _hasAnyExact(dangerText, dangerTokens, _physicalDangerTermsEs))
        ? 0.92
        : 0.01;
    final danger = math.max(physicalDanger, selfHarm);

    final aboutChild =
        _hasAny(folded, tokens, const [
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

    final isSpanish = _hasAnyExact(folded, tokens, const [
      'hola',
      'ayuda',
      'licencia',
      'nacimiento',
      'nombre',
      'tribunal',
      'corte',
      'divorcio',
      'necesito',
      'quiero',
      'morir',
      'miedo',
      'pega',
      'golpea',
      'segura',
      'seguro',
      'violencia',
      'proteccion',
      'restriccion',
      'suicidio',
      'suicida',
      'refugio',
      'cambio',
      'acta',
      'certificado',
      'matrimonio',
    ]);

    final hasCourtDone =
        _hasAnyPhrase(folded, const [
          'already got my court order',
          'already got a court order',
          'already have a court order',
          'already have my court order',
          'already have the signed order',
          'already have a signed court order',
          'court already changed',
          'signed court order',
          'signed order',
          'judge approved',
          'judge signed',
          'court granted',
          'name change went through',
        ])
        ? 0.92
        : _hasAnyPhrase(folded, const ['went to court', 'filed in court'])
        ? 0.45
        : 0.05;

    final hasDivorce =
        (_hasAnyExact(folded, tokens, const ['decree', 'decrees']) ||
            _hasAny(folded, tokens, const ['divorce', 'maiden']))
        ? 0.92
        : 0.02;

    final hasMarriage =
        _hasAnyExact(folded, tokens, const [
          'married',
          'marriage certificate',
          'just got married',
          'wedding',
          'spouse',
        ])
        ? 0.92
        : 0.02;

    final hasSsnDone =
        _hasAnyPhrase(folded, const [
          'updated social security',
          'already updated social security',
          'already updated my social security',
          'social security is done',
          'ssa done',
        ])
        ? 0.90
        : 0.02;

    final goalBirth =
        _hasAny(folded, tokens, const ['birth', 'certificate', 'vital'])
        ? 0.90
        : 0.04;

    final goalLicense =
        (_hasAnyExact(folded, tokens, const [
              'driver',
              'drivers',
              'dmv',
              'dld',
              'state id',
            ]) ||
            _hasAny(folded, tokens, const ['license']))
        ? 0.90
        : 0.10;

    final goalSsn = _hasAny(folded, tokens, const ['social', 'security', 'ssn'])
        ? 0.90
        : (goalLicense > 0.6 || hasDivorce > 0.6 || hasMarriage > 0.6
              ? 0.65
              : 0.10);

    final goalPassport = _hasAny(folded, tokens, const ['passport'])
        ? 0.90
        : 0.03;

    final goalCourt =
        _hasAny(folded, tokens, const [
          'name',
          'court',
          'legal',
          'petition',
          'judge',
        ])
        ? 0.90
        : 0.25;

    final feeBarrier =
        (_hasAnyExact(folded, tokens, const ['waiver', 'waivers']) ||
            _hasAny(folded, tokens, const [
              'fee',
              'fees',
              'money',
              'afford',
              'broke',
              'cost',
              'pay',
            ]))
        ? 0.92
        : 0.05;

    final privFear =
        (_hasAnyExact(folded, tokens, const ['scared']) ||
            _hasAny(folded, tokens, const [
              'newspaper',
              'publish',
              'privacy',
              'stalker',
              'afraid',
              'public',
              'address',
            ]))
        ? 0.90
        : 0.05;

    final missDocs =
        (_hasAnyExact(folded, tokens, const ['locked']) ||
            _hasAny(folded, tokens, const [
              'lost',
              'missing',
              'stolen',
              'expired',
            ]))
        ? 0.88
        : 0.05;

    final overwhelm =
        _hasAny(folded, tokens, const [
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
      doneMarriageCert: hasMarriage,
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

  static String _normalizeApostrophes(String input) {
    return input
        .replaceAll('\u2018', "'")
        .replaceAll('\u2019', "'")
        .replaceAll('\u02BC', "'");
  }

  static String _expandContractions(String lower) {
    return lower
        .replaceAll(RegExp(r"\bdon'?t\b"), 'do not')
        .replaceAll(RegExp(r"\bcan'?t\b"), 'cannot')
        .replaceAll(RegExp(r"\bwon'?t\b"), 'will not')
        .replaceAll(RegExp(r"\bi'?m\b"), 'i am')
        .replaceAll(RegExp(r"\bhe's\b"), 'he is')
        .replaceAll(RegExp(r"\bshe's\b"), 'she is')
        .replaceAll(RegExp(r"\bthey're\b"), 'they are')
        .replaceAll(RegExp(r"\bisn'?t\b"), 'is not')
        .replaceAll(RegExp(r"\baren'?t\b"), 'are not')
        .replaceAll(RegExp(r"\bdidn'?t\b"), 'did not')
        .replaceAll(RegExp(r"\bdoesn'?t\b"), 'does not');
  }

  static String _foldSpanishAccents(String lower) {
    return lower
        .replaceAll('\u00E1', 'a')
        .replaceAll('\u00E9', 'e')
        .replaceAll('\u00ED', 'i')
        .replaceAll('\u00F3', 'o')
        .replaceAll('\u00FA', 'u')
        .replaceAll('\u00FC', 'u')
        .replaceAll('\u00F1', 'n');
  }

  static StateDistribution _detectBirthState(
    String folded,
    String rawNormalized,
  ) {
    final m = _bornClauseRe.firstMatch(folded);
    if (m != null) {
      final rawMatch = _bornClauseRe.firstMatch(rawNormalized);
      return _detectState(m.group(1)!, rawCaseText: rawMatch?.group(1));
    }
    final certPrefix = _birthCertPrefixRe.firstMatch(folded);
    if (certPrefix != null) {
      final rawCert = _birthCertPrefixRe.firstMatch(rawNormalized);
      return _detectState(certPrefix.group(1)!, rawCaseText: rawCert?.group(1));
    }
    return StateDistribution.allUnclear;
  }

  static StateDistribution _detectState(
    String foldedText, {
    String? rawCaseText,
  }) {
    final tokens = foldedText
        .split(RegExp(r'[^a-z0-9]+'))
        .where((t) => t.isNotEmpty)
        .toList();

    // 1. Explicit state names before city lists to avoid "Sandy, Oregon" -> Utah.
    if (_hasAnyExact(foldedText, tokens, const ['utah'])) {
      return _utahDist();
    }
    if (_hasAnyExact(foldedText, tokens, const ['idaho'])) {
      return _idahoDist();
    }
    if (_hasAnyExact(foldedText, tokens, const ['montana'])) {
      return _montanaDist();
    }
    if (_hasAnyExact(foldedText, tokens, const ['wyoming'])) {
      return _wyomingDist();
    }
    if (_hasAnyExact(foldedText, tokens, _otherStateNames)) {
      return _otherDist();
    }

    // 2. Comma-delimited postal codes (, XX).
    final commaPostalRe = RegExp(r',\s*([a-z]{2})\b');
    for (final m in commaPostalRe.allMatches(foldedText)) {
      final code = m.group(1)!;
      if (code == 'ut') return _utahDist();
      if (code == 'mt') return _montanaDist();
      if (code == 'wy') return _wyomingDist();
      if (_unambiguousOtherPostalCodes.contains(code)) {
        return _otherDist();
      }
    }

    if (rawCaseText != null) {
      final upperPostalRe = RegExp(
        r'\b([A-Za-z]+(?:\s+[A-Za-z]+)?),\s*(ID|OR|IN|ME|OK|OH|HI|AL|DE|LA|MA)\b',
      );
      for (final m in upperPostalRe.allMatches(rawCaseText)) {
        final prefixWords = m.group(1)!.toLowerCase().split(RegExp(r'\s+'));
        final lastPrefixWord = prefixWords.last;
        if (_nonCityPrefixWords.contains(lastPrefixWord)) {
          continue;
        }
        final code = m.group(2)!;
        if (!_ambiguousUppercasePostalCodes.contains(code)) {
          continue;
        }
        if (code == 'ID') {
          return _idahoDist();
        }
        return _otherDist();
      }
    }

    // 3. Exact city-name lookup (never open edit distance).
    if (_hasAnyExact(foldedText, tokens, _utahCities)) {
      return _utahDist();
    }
    if (_hasAnyExact(foldedText, tokens, _idahoCities)) {
      return _idahoDist();
    }
    if (_hasAnyExact(foldedText, tokens, _montanaCities)) {
      return _montanaDist();
    }
    if (_hasAnyExact(foldedText, tokens, _wyomingCities)) {
      return _wyomingDist();
    }
    if (_hasAnyExact(foldedText, tokens, _otherCities)) {
      return _otherDist();
    }
    return StateDistribution.allUnclear;
  }

  static StateDistribution _utahDist() => const StateDistribution(
    utah: 0.92,
    idaho: 0.02,
    montana: 0.02,
    wyoming: 0.01,
    other: 0.02,
    unclear: 0.01,
  );

  static StateDistribution _idahoDist() => const StateDistribution(
    utah: 0.02,
    idaho: 0.92,
    montana: 0.02,
    wyoming: 0.01,
    other: 0.02,
    unclear: 0.01,
  );

  static StateDistribution _montanaDist() => const StateDistribution(
    utah: 0.02,
    idaho: 0.02,
    montana: 0.92,
    wyoming: 0.01,
    other: 0.02,
    unclear: 0.01,
  );

  static StateDistribution _wyomingDist() => const StateDistribution(
    utah: 0.02,
    idaho: 0.02,
    montana: 0.02,
    wyoming: 0.91,
    other: 0.02,
    unclear: 0.01,
  );

  static StateDistribution _otherDist() => const StateDistribution(
    utah: 0.01,
    idaho: 0.01,
    montana: 0.01,
    wyoming: 0.01,
    other: 0.94,
    unclear: 0.02,
  );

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
      if (term.contains(' ') || term.contains('-')) {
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
