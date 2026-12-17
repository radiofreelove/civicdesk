import 'dart:math' as math;

import 'package:civicdesk_decide/civicdesk_decide.dart';

/// Offline, typo-tolerant rule matcher producing the same [DecisionVector] shape
/// as `gemini-decision-2` when spend limits pause AI or in under-18 fallback mode.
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
  ];

  static const List<String> _idahoTerms = [
    'idaho',
    'boise',
    'meridian',
    'nampa',
    'twin falls',
    'pocatello',
    'idaho falls',
  ];

  static const List<String> _montanaTerms = [
    'montana',
    'missoula',
    'bozeman',
    'billings',
    'helena',
    'great falls',
    'kalispell',
  ];

  static const List<String> _wyomingTerms = [
    'wyoming',
    'cheyenne',
    'casper',
    'laramie',
    'gillette',
    'jackson',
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

    final danger =
        _hasAny(lower, tokens, const [
          'danger',
          'hurt',
          'threat',
          'threatened',
          'locked out',
          'abuse',
          'abusive',
          'hit',
          'unsafe',
          'kill',
          'suicide',
          'stalking',
          'protective order',
        ])
        ? 0.90
        : 0.01;

    final aboutChild =
        _hasAny(lower, tokens, const [
          'child',
          'teen',
          'teenager',
          'daughter',
          'son',
          'minor',
          'kid',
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
          'already have a court order',
          'already have the signed order',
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
      aboutChild: aboutChild,
      goalLegalName: goalCourt,
      goalLicenseId: goalLicense,
      goalBirthCert: goalBirth,
      goalSsn: goalSsn,
      goalPassport: goalPassport,
      goalProtectiveOrder: danger >= 0.20 ? 0.90 : 0.02,
      doneCourtOrder: hasCourtDone,
      doneDivorceDecree: hasDivorce,
      doneSsnUpdate: hasSsnDone,
      feeBarrier: feeBarrier,
      privacyPubFear: privFear,
      missingDocsBarrier: missDocs,
      overwhelmScore: overwhelm,
      overwhelmConfidence: 0.80,
      usedFallback: true,
      sourceNote: 'civicdesk_match (plain Dart fallback)',
    );
  }

  static StateDistribution _detectBirthState(String lower) {
    final m = RegExp(r'born(?:\s+in)?\s+([a-z\s.]{2,24})').firstMatch(lower);
    if (m == null) {
      return StateDistribution.allUnclear;
    }
    return _detectState(m.group(1)!);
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
