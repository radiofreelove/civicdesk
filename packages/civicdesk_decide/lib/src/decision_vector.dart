import 'dart:convert';

import 'package:meta/meta.dart';

/// Probability distribution over the 6 state buckets returned by Decision 2.
@immutable
final class StateDistribution {
  const StateDistribution({
    required this.utah,
    required this.idaho,
    required this.montana,
    required this.wyoming,
    required this.other,
    required this.unclear,
  });

  factory StateDistribution.fromMap(Map<String, Object?> raw) {
    double read(String k) => (raw[k] as num?)?.toDouble() ?? 0.0;
    return StateDistribution(
      utah: read('utah'),
      idaho: read('idaho'),
      montana: read('montana'),
      wyoming: read('wyoming'),
      other: read('other'),
      unclear: read('unclear'),
    );
  }

  static const StateDistribution allUnclear = StateDistribution(
    utah: 0.0,
    idaho: 0.0,
    montana: 0.0,
    wyoming: 0.0,
    other: 0.0,
    unclear: 1.0,
  );

  final double utah;
  final double idaho;
  final double montana;
  final double wyoming;
  final double other;
  final double unclear;

  ({String key, double prob}) top() {
    final entries = [
      ('utah', utah),
      ('idaho', idaho),
      ('montana', montana),
      ('wyoming', wyoming),
      ('other', other),
      ('unclear', unclear),
    ];
    var best = entries.first;
    for (final entry in entries.skip(1)) {
      if (entry.$2 > best.$2) {
        best = entry;
      }
    }
    return (key: best.$1, prob: best.$2);
  }

  Map<String, double> toMap() => {
    'utah': utah,
    'idaho': idaho,
    'montana': montana,
    'wyoming': wyoming,
    'other': other,
    'unclear': unclear,
  };
}

/// Complete 18-signal vector returned by either `gemini-decision-2` or `civicdesk_match`.
@immutable
final class DecisionVector {
  const DecisionVector({
    required this.residenceState,
    required this.birthState,
    required this.languageChoice,
    required this.languageConfidence,
    required this.immediateDanger,
    required this.aboutChild,
    required this.goalLegalName,
    required this.goalLicenseId,
    required this.goalBirthCert,
    required this.goalSsn,
    required this.goalPassport,
    required this.goalProtectiveOrder,
    required this.doneCourtOrder,
    required this.doneDivorceDecree,
    required this.doneSsnUpdate,
    required this.feeBarrier,
    required this.privacyPubFear,
    required this.missingDocsBarrier,
    required this.overwhelmScore,
    required this.overwhelmConfidence,
    this.blockedBySafety = false,
    this.usedFallback = false,
    this.sourceNote = 'gemini-decision-2',
  });

  factory DecisionVector.fromCompactToken(String encoded) {
    final normalized = base64Url.normalize(encoded.trim());
    final raw = jsonDecode(utf8.decode(base64Url.decode(normalized)));
    if (raw is! Map<String, Object?>) {
      throw const FormatException('Invalid decision vector token.');
    }
    double r(String k) => (raw[k] as num?)?.toDouble() ?? 0.0;
    return DecisionVector(
      residenceState: StateDistribution.fromMap(
        raw['rs'] as Map<String, Object?>? ?? const {},
      ),
      birthState: StateDistribution.fromMap(
        raw['bs'] as Map<String, Object?>? ?? const {},
      ),
      languageChoice: (raw['lc'] as String?) ?? 'english',
      languageConfidence: r('lp'),
      immediateDanger: r('idg'),
      aboutChild: r('ac'),
      goalLegalName: r('gln'),
      goalLicenseId: r('gli'),
      goalBirthCert: r('gbc'),
      goalSsn: r('gsn'),
      goalPassport: r('gpp'),
      goalProtectiveOrder: r('gpo'),
      doneCourtOrder: r('dco'),
      doneDivorceDecree: r('ddd'),
      doneSsnUpdate: r('dsu'),
      feeBarrier: r('fb'),
      privacyPubFear: r('pf'),
      missingDocsBarrier: r('md'),
      overwhelmScore: (raw['os'] as num?)?.toInt() ?? 1,
      overwhelmConfidence: r('oc'),
      blockedBySafety: (raw['bsa'] as bool?) ?? false,
      usedFallback: (raw['fbk'] as bool?) ?? false,
      sourceNote: (raw['src'] as String?) ?? 'compact',
    );
  }

  final StateDistribution residenceState;
  final StateDistribution birthState;
  final String languageChoice;
  final double languageConfidence;
  final double immediateDanger;
  final double aboutChild;
  final double goalLegalName;
  final double goalLicenseId;
  final double goalBirthCert;
  final double goalSsn;
  final double goalPassport;
  final double goalProtectiveOrder;
  final double doneCourtOrder;
  final double doneDivorceDecree;
  final double doneSsnUpdate;
  final double feeBarrier;
  final double privacyPubFear;
  final double missingDocsBarrier;
  final int overwhelmScore;
  final double overwhelmConfidence;
  final bool blockedBySafety;
  final bool usedFallback;
  final String sourceNote;

  /// Serializes ONLY numeric probabilities and enum codes (never visitor text)
  /// so stateless follow-up forms (`POST /resolve`) avoid re-calling Gemini.
  String toCompactToken() {
    double q(double v) => (v * 100).round() / 100.0;
    Map<String, double> qState(StateDistribution s) => {
      'utah': q(s.utah),
      'idaho': q(s.idaho),
      'montana': q(s.montana),
      'wyoming': q(s.wyoming),
      'other': q(s.other),
      'unclear': q(s.unclear),
    };
    final payload = {
      'rs': qState(residenceState),
      'bs': qState(birthState),
      'lc': languageChoice,
      'lp': q(languageConfidence),
      'idg': q(immediateDanger),
      'ac': q(aboutChild),
      'gln': q(goalLegalName),
      'gli': q(goalLicenseId),
      'gbc': q(goalBirthCert),
      'gsn': q(goalSsn),
      'gpp': q(goalPassport),
      'gpo': q(goalProtectiveOrder),
      'dco': q(doneCourtOrder),
      'ddd': q(doneDivorceDecree),
      'dsu': q(doneSsnUpdate),
      'fb': q(feeBarrier),
      'pf': q(privacyPubFear),
      'md': q(missingDocsBarrier),
      'os': overwhelmScore,
      'oc': q(overwhelmConfidence),
      'bsa': blockedBySafety,
      'fbk': usedFallback,
      'src': sourceNote,
    };
    return base64UrlEncode(utf8.encode(jsonEncode(payload)));
  }
}
