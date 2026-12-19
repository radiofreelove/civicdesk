import 'dart:convert';

import 'package:meta/meta.dart';

/// Reason the offline matcher was used instead of Gemini Decision 2.
enum FallbackReason {
  none('none'),
  budgetCap('budget_cap'),
  unavailable('unavailable');

  const FallbackReason(this.id);
  final String id;

  static FallbackReason parse(String? raw) {
    for (final reason in FallbackReason.values) {
      if (reason.id == raw) {
        return reason;
      }
    }
    return FallbackReason.none;
  }
}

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
    double read(String k) {
      final v = (raw[k] as num?)?.toDouble();
      if (v == null || !v.isFinite) {
        return 0.0;
      }
      return v.clamp(0.0, 1.0);
    }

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

/// Complete 19-question signal vector returned by either `gemini-decision-2` or `civicdesk_match`.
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
    this.doneMarriageCert = 0.0,
    this.selfHarmCrisis = 0.0,
    this.blockedBySafety = false,
    this.usedFallback = false,
    this.fallbackReason = FallbackReason.none,
    this.sourceNote = 'gemini-decision-2',
  });

  factory DecisionVector.fromCompactToken(String encoded) {
    final normalized = base64Url.normalize(encoded.trim());
    final raw = jsonDecode(utf8.decode(base64Url.decode(normalized)));
    if (raw is! Map<String, Object?>) {
      throw const FormatException('Invalid decision vector token.');
    }
    double r(String k) {
      final v = (raw[k] as num?)?.toDouble();
      if (v == null || !v.isFinite) {
        return 0.0;
      }
      return v.clamp(0.0, 1.0);
    }

    final usedFallback = (raw['fbk'] as bool?) ?? false;
    final rawReason = raw['fbr'] as String?;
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
      selfHarmCrisis: r('shc'),
      aboutChild: r('ac'),
      goalLegalName: r('gln'),
      goalLicenseId: r('gli'),
      goalBirthCert: r('gbc'),
      goalSsn: r('gsn'),
      goalPassport: r('gpp'),
      goalProtectiveOrder: r('gpo'),
      doneCourtOrder: r('dco'),
      doneDivorceDecree: r('ddd'),
      doneMarriageCert: r('dmc'),
      doneSsnUpdate: r('dsu'),
      feeBarrier: r('fb'),
      privacyPubFear: r('pf'),
      missingDocsBarrier: r('md'),
      overwhelmScore: ((raw['os'] as num?)?.toInt() ?? 1).clamp(1, 3),
      overwhelmConfidence: r('oc'),
      blockedBySafety: (raw['bsa'] as bool?) ?? false,
      usedFallback: usedFallback,
      fallbackReason: rawReason != null
          ? FallbackReason.parse(rawReason)
          : (usedFallback ? FallbackReason.unavailable : FallbackReason.none),
      sourceNote: (raw['src'] as String?) ?? 'compact',
    );
  }

  final StateDistribution residenceState;
  final StateDistribution birthState;
  final String languageChoice;
  final double languageConfidence;
  final double immediateDanger;
  final double selfHarmCrisis;
  final double aboutChild;
  final double goalLegalName;
  final double goalLicenseId;
  final double goalBirthCert;
  final double goalSsn;
  final double goalPassport;
  final double goalProtectiveOrder;
  final double doneCourtOrder;
  final double doneDivorceDecree;
  final double doneMarriageCert;
  final double doneSsnUpdate;
  final double feeBarrier;
  final double privacyPubFear;
  final double missingDocsBarrier;
  final int overwhelmScore;
  final double overwhelmConfidence;
  final bool blockedBySafety;
  final bool usedFallback;
  final FallbackReason fallbackReason;
  final String sourceNote;

  /// Returns a copy overriding fallback status/reason while keeping all probability signals.
  DecisionVector copyWith({
    bool? usedFallback,
    FallbackReason? fallbackReason,
    String? sourceNote,
  }) {
    return DecisionVector(
      residenceState: residenceState,
      birthState: birthState,
      languageChoice: languageChoice,
      languageConfidence: languageConfidence,
      immediateDanger: immediateDanger,
      selfHarmCrisis: selfHarmCrisis,
      aboutChild: aboutChild,
      goalLegalName: goalLegalName,
      goalLicenseId: goalLicenseId,
      goalBirthCert: goalBirthCert,
      goalSsn: goalSsn,
      goalPassport: goalPassport,
      goalProtectiveOrder: goalProtectiveOrder,
      doneCourtOrder: doneCourtOrder,
      doneDivorceDecree: doneDivorceDecree,
      doneMarriageCert: doneMarriageCert,
      doneSsnUpdate: doneSsnUpdate,
      feeBarrier: feeBarrier,
      privacyPubFear: privacyPubFear,
      missingDocsBarrier: missingDocsBarrier,
      overwhelmScore: overwhelmScore,
      overwhelmConfidence: overwhelmConfidence,
      blockedBySafety: blockedBySafety,
      usedFallback: usedFallback ?? this.usedFallback,
      fallbackReason: fallbackReason ?? this.fallbackReason,
      sourceNote: sourceNote ?? this.sourceNote,
    );
  }

  /// Takes the maximum danger, self-harm, and protective-order signals from
  /// [backstop] so deterministic safety detection always guards live AI calls.
  DecisionVector withSafetyBackstop(DecisionVector backstop) {
    final maxDanger = backstop.immediateDanger > immediateDanger
        ? backstop.immediateDanger
        : immediateDanger;
    final maxSelfHarm = backstop.selfHarmCrisis > selfHarmCrisis
        ? backstop.selfHarmCrisis
        : selfHarmCrisis;
    final maxProtectiveOrder =
        backstop.goalProtectiveOrder > goalProtectiveOrder
        ? backstop.goalProtectiveOrder
        : goalProtectiveOrder;
    final raised =
        maxDanger > immediateDanger ||
        maxSelfHarm > selfHarmCrisis ||
        maxProtectiveOrder > goalProtectiveOrder;
    if (!raised) {
      return this;
    }
    return DecisionVector(
      residenceState: residenceState,
      birthState: birthState,
      languageChoice: languageChoice,
      languageConfidence: languageConfidence,
      immediateDanger: maxDanger,
      selfHarmCrisis: maxSelfHarm,
      aboutChild: aboutChild,
      goalLegalName: goalLegalName,
      goalLicenseId: goalLicenseId,
      goalBirthCert: goalBirthCert,
      goalSsn: goalSsn,
      goalPassport: goalPassport,
      goalProtectiveOrder: maxProtectiveOrder,
      doneCourtOrder: doneCourtOrder,
      doneDivorceDecree: doneDivorceDecree,
      doneMarriageCert: doneMarriageCert,
      doneSsnUpdate: doneSsnUpdate,
      feeBarrier: feeBarrier,
      privacyPubFear: privacyPubFear,
      missingDocsBarrier: missingDocsBarrier,
      overwhelmScore: overwhelmScore,
      overwhelmConfidence: overwhelmConfidence,
      blockedBySafety: blockedBySafety,
      usedFallback: usedFallback,
      fallbackReason: fallbackReason,
      sourceNote: '$sourceNote+safety_backstop',
    );
  }

  /// Returns a copy with safety triggers cleared after the visitor explicitly confirms
  /// their note is not about safety, so follow-up screens never loop back to safety help.
  DecisionVector withoutSafetyTrigger() {
    return DecisionVector(
      residenceState: residenceState,
      birthState: birthState,
      languageChoice: languageChoice,
      languageConfidence: languageConfidence,
      immediateDanger: 0.0,
      selfHarmCrisis: 0.0,
      aboutChild: aboutChild,
      goalLegalName: goalLegalName,
      goalLicenseId: goalLicenseId,
      goalBirthCert: goalBirthCert,
      goalSsn: goalSsn,
      goalPassport: goalPassport,
      goalProtectiveOrder: 0.0,
      doneCourtOrder: doneCourtOrder,
      doneDivorceDecree: doneDivorceDecree,
      doneMarriageCert: doneMarriageCert,
      doneSsnUpdate: doneSsnUpdate,
      feeBarrier: feeBarrier,
      privacyPubFear: privacyPubFear,
      missingDocsBarrier: missingDocsBarrier,
      overwhelmScore: overwhelmScore,
      overwhelmConfidence: overwhelmConfidence,
      blockedBySafety: false,
      usedFallback: usedFallback,
      fallbackReason: fallbackReason,
      sourceNote: sourceNote,
    );
  }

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
      'shc': q(selfHarmCrisis),
      'ac': q(aboutChild),
      'gln': q(goalLegalName),
      'gli': q(goalLicenseId),
      'gbc': q(goalBirthCert),
      'gsn': q(goalSsn),
      'gpp': q(goalPassport),
      'gpo': q(goalProtectiveOrder),
      'dco': q(doneCourtOrder),
      'ddd': q(doneDivorceDecree),
      'dmc': q(doneMarriageCert),
      'dsu': q(doneSsnUpdate),
      'fb': q(feeBarrier),
      'pf': q(privacyPubFear),
      'md': q(missingDocsBarrier),
      'os': overwhelmScore,
      'oc': q(overwhelmConfidence),
      'bsa': blockedBySafety,
      'fbk': usedFallback,
      'fbr': fallbackReason.id,
      'src': sourceNote,
    };
    return base64UrlEncode(utf8.encode(jsonEncode(payload)));
  }
}
