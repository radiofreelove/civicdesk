import 'package:civicdesk_model/civicdesk_model.dart';
import 'package:meta/meta.dart';

import 'decision_vector.dart';

/// Optional tiebreaker answer chosen by the visitor on Screen 2.
enum CourtDoneAnswer { yes, no, unsure }

/// Union outcome produced deterministically from a [DecisionVector].
sealed class RouteResolution {
  const RouteResolution({required this.vector, required this.routingReason});

  final DecisionVector vector;
  final String routingReason;
}

/// Immediate safety and protective-order screen shown whenever danger >= 0.20.
@immutable
final class SafetyResolution extends RouteResolution {
  const SafetyResolution({
    required super.vector,
    required super.routingReason,
    required this.card,
  });

  final RouteCard card;
}

/// One-tap state selector when `residence_state` confidence is below 0.80.
@immutable
final class StateChoiceResolution extends RouteResolution {
  const StateChoiceResolution({
    required super.vector,
    required super.routingReason,
    required this.topGuess,
  });

  final String topGuess;
}

/// Single follow-up screen when court-order completion sits between 0.20 and 0.70.
@immutable
final class TiebreakResolution extends RouteResolution {
  const TiebreakResolution({
    required super.vector,
    required super.routingReason,
    required this.resolvedState,
  });

  final CivicState resolvedState;
}

/// Neurodivergent-friendly 1 to 3 step Route Pass ("One step today" + parked).
@immutable
final class RoutePassResolution extends RouteResolution {
  const RoutePassResolution({
    required super.vector,
    required super.routingReason,
    required this.residenceState,
    required this.birthState,
    required this.stepToday,
    required this.parkedSteps,
    required this.showCalmBanner,
    required this.openFeeWaiver,
    required this.openPrivacySafety,
    required this.openBeforeYouStart,
    required this.aboutChild,
    required this.unclearCourtNote,
  });

  final CivicState residenceState;
  final CivicState birthState;
  final RouteCard stepToday;
  final List<RouteCard> parkedSteps;
  final bool showCalmBanner;
  final bool openFeeWaiver;
  final bool openPrivacySafety;
  final bool openBeforeYouStart;
  final bool aboutChild;
  final bool unclearCourtNote;
}

/// Deterministic dependency graph turning Decision 2 probabilities into approved cards.
final class RouteAssembler {
  const RouteAssembler._();

  static const double dangerCutoff = 0.20;
  static const double stateConfidenceCutoff = 0.80;
  static const double goalCutoff = 0.60;
  static const double barrierAutoOpenCutoff = 0.60;

  /// Resolves [vector] against the catalog [cardsById].
  static RouteResolution resolve({
    required DecisionVector vector,
    required Map<String, RouteCard> cardsById,
    CivicState? stateOverride,
    CourtDoneAnswer? courtDoneOverride,
  }) {
    if (vector.immediateDanger >= dangerCutoff || vector.blockedBySafety) {
      final safetyCard =
          cardsById['ut_protective_order_safety'] ?? cardsById.values.first;
      return SafetyResolution(
        vector: vector,
        routingReason: vector.blockedBySafety
            ? 'Safety block triggered protective screen.'
            : 'Danger signal (${vector.immediateDanger.toStringAsFixed(2)}) met or exceeded $dangerCutoff.',
        card: safetyCard,
      );
    }

    final resTop = vector.residenceState.top();
    final CivicState residenceState;
    if (stateOverride != null) {
      residenceState = stateOverride;
    } else if (resTop.prob >= stateConfidenceCutoff &&
        resTop.key != 'unclear' &&
        resTop.key != 'other') {
      residenceState = _mapStateName(resTop.key);
    } else {
      return StateChoiceResolution(
        vector: vector,
        routingReason:
            'Residence state unclear (${resTop.key}: ${resTop.prob.toStringAsFixed(2)} < $stateConfidenceCutoff).',
        topGuess: resTop.key,
      );
    }

    final birthTop = vector.birthState.top();
    final birthState =
        (birthTop.prob >= stateConfidenceCutoff &&
            birthTop.key != 'unclear' &&
            birthTop.key != 'other')
        ? _mapStateName(birthTop.key)
        : residenceState;

    final needsDownstream =
        vector.goalLicenseId >= goalCutoff ||
        vector.goalBirthCert >= goalCutoff ||
        vector.goalSsn >= goalCutoff;

    final courtAmbiguous =
        courtDoneOverride == null &&
        vector.doneCourtOrder >= 0.20 &&
        vector.doneCourtOrder < 0.70 &&
        vector.doneDivorceDecree < 0.70 &&
        needsDownstream;

    if (courtAmbiguous) {
      return TiebreakResolution(
        vector: vector,
        routingReason:
            'Court order status ambiguous (done_court_order = ${vector.doneCourtOrder.toStringAsFixed(2)}).',
        resolvedState: residenceState,
      );
    }

    final hasCourtOrder =
        courtDoneOverride == CourtDoneAnswer.yes ||
        vector.doneCourtOrder >= 0.70;
    final hasDivorceDecree = vector.doneDivorceDecree >= 0.70;

    final orderedCards = <RouteCard>[];
    void addIfPresent(String cardId) {
      final card = cardsById[cardId];
      if (card != null && !orderedCards.any((c) => c.id == card.id)) {
        orderedCards.add(card);
      }
    }

    if (hasDivorceDecree) {
      addIfPresent('${residenceState.code}_divorce_name_restore');
      addIfPresent('us_social_security_name_update');
      if (vector.goalLicenseId >= goalCutoff) {
        addIfPresent('${residenceState.code}_driver_license_name_update');
      }
    } else {
      if (!hasCourtOrder) {
        addIfPresent('${residenceState.code}_adult_name_change');
      }
      if (vector.goalSsn >= goalCutoff ||
          vector.goalLicenseId >= goalCutoff ||
          hasCourtOrder) {
        if (vector.doneSsnUpdate < 0.70) {
          addIfPresent('us_social_security_name_update');
        }
      }
      if (vector.goalLicenseId >= goalCutoff) {
        addIfPresent('${residenceState.code}_driver_license_name_update');
      }
    }

    if (vector.goalBirthCert >= goalCutoff) {
      addIfPresent('${birthState.code}_birth_certificate_amendment');
    }
    if (vector.goalPassport >= goalCutoff) {
      addIfPresent('us_passport_name_update');
    }

    // Fallback to Utah adult name change if no specific card existed for an out-of-pilot state.
    if (orderedCards.isEmpty) {
      addIfPresent('${residenceState.code}_adult_name_change');
      if (orderedCards.isEmpty) {
        addIfPresent('ut_adult_name_change');
      }
    }

    final capped = orderedCards.take(3).toList();
    final stepToday = capped.first;
    final parked = capped.skip(1).toList();

    final notes = <String>[
      if (hasDivorceDecree) 'skipped court petition via divorce decree',
      if (hasCourtOrder) 'skipped court petition (order already signed)',
      if (birthState != residenceState && vector.goalBirthCert >= goalCutoff)
        'split residence (${residenceState.name}) and birth state (${birthState.name})',
      if (vector.feeBarrier >= barrierAutoOpenCutoff) 'auto-opened fee waiver',
      if (vector.privacyPubFear >= barrierAutoOpenCutoff)
        'auto-opened privacy guide',
    ];

    return RoutePassResolution(
      vector: vector,
      routingReason:
          'Assembled ${capped.length}-step Route Pass (${notes.isEmpty ? "standard order" : notes.join(", ")}).',
      residenceState: residenceState,
      birthState: birthState,
      stepToday: stepToday,
      parkedSteps: parked,
      showCalmBanner: vector.overwhelmScore >= 2 || parked.isNotEmpty,
      openFeeWaiver: vector.feeBarrier >= barrierAutoOpenCutoff,
      openPrivacySafety: vector.privacyPubFear >= barrierAutoOpenCutoff,
      openBeforeYouStart: vector.missingDocsBarrier >= barrierAutoOpenCutoff,
      aboutChild: vector.aboutChild >= 0.70,
      unclearCourtNote: courtDoneOverride == CourtDoneAnswer.unsure,
    );
  }

  static CivicState _mapStateName(String key) {
    return switch (key) {
      'utah' => CivicState.ut,
      'idaho' => CivicState.id,
      'montana' => CivicState.mt,
      'wyoming' => CivicState.wy,
      _ => CivicState.ut,
    };
  }
}
