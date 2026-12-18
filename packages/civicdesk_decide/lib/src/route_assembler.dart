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

  /// Whether the visitor wrote in Spanish with high confidence.
  bool get isSpanish =>
      vector.languageChoice == 'spanish' && vector.languageConfidence >= 0.70;
}

/// Immediate safety and crisis screen shown whenever danger, self-harm, or protective-order intent triggers.
@immutable
final class SafetyResolution extends RouteResolution {
  const SafetyResolution({
    required super.vector,
    required super.routingReason,
    required this.card,
    this.secondaryCard,
    this.isSelfHarmCrisis = false,
    this.resolvedState,
  });

  final RouteCard card;
  final RouteCard? secondaryCard;
  final bool isSelfHarmCrisis;
  final CivicState? resolvedState;
}

/// One-tap state selector when `residence_state` is unclear or low confidence.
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

/// Honest out-of-scope response when a state is outside Utah and the Idaho preview.
@immutable
final class OutOfScopeResolution extends RouteResolution {
  const OutOfScopeResolution({
    required super.vector,
    required super.routingReason,
    required this.requestedState,
    required this.federalCards,
    this.optionalBirthCard,
    this.unclearBirthState = false,
  });

  final CivicState requestedState;
  final List<RouteCard> federalCards;
  final RouteCard? optionalBirthCard;
  final bool unclearBirthState;
}

/// Neurodivergent-friendly Route Pass ("One step today" + parked errands in order).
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
    this.unmappedBirthState = false,
  });

  final CivicState residenceState;
  final CivicState? birthState;
  final RouteCard stepToday;
  final List<RouteCard> parkedSteps;
  final bool showCalmBanner;
  final bool openFeeWaiver;
  final bool openPrivacySafety;
  final bool openBeforeYouStart;
  final bool aboutChild;
  final bool unclearCourtNote;
  final bool unmappedBirthState;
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
    final resTop = vector.residenceState.top();
    final CivicState? safetyState =
        stateOverride ??
        ((resTop.prob >= stateConfidenceCutoff && resTop.key != 'unclear')
            ? _mapStateName(resTop.key)
            : null);

    if (vector.immediateDanger >= dangerCutoff ||
        vector.selfHarmCrisis >= dangerCutoff ||
        vector.goalProtectiveOrder >= goalCutoff ||
        vector.blockedBySafety) {
      final isSelfHarm =
          vector.selfHarmCrisis >= dangerCutoff &&
          (vector.selfHarmCrisis >= vector.immediateDanger - 0.15 ||
              vector.goalProtectiveOrder < goalCutoff);
      if (isSelfHarm) {
        final crisisCard =
            cardsById['us_crisis_lifeline_988'] ??
            cardsById['us_national_safety_support'] ??
            cardsById.values.first;
        final dvCard = safetyState == CivicState.ut
            ? (cardsById['ut_protective_order_safety'] ??
                  cardsById['us_national_safety_support'])
            : cardsById['us_national_safety_support'];
        return SafetyResolution(
          vector: vector,
          routingReason:
              'Self-harm crisis signal (${vector.selfHarmCrisis.toStringAsFixed(2)}) met or exceeded $dangerCutoff.',
          card: crisisCard,
          secondaryCard: dvCard != null && dvCard.id != crisisCard.id
              ? dvCard
              : null,
          isSelfHarmCrisis: true,
          resolvedState: safetyState,
        );
      }

      final RouteCard safetyCard;
      final RouteCard? secondaryCard;
      if (safetyState == CivicState.ut &&
          cardsById.containsKey('ut_protective_order_safety')) {
        safetyCard = cardsById['ut_protective_order_safety']!;
        secondaryCard = cardsById['us_crisis_lifeline_988'];
      } else {
        safetyCard =
            cardsById['us_national_safety_support'] ?? cardsById.values.first;
        secondaryCard = cardsById['us_crisis_lifeline_988'];
      }
      return SafetyResolution(
        vector: vector,
        routingReason: vector.blockedBySafety
            ? 'Safety block triggered national protective screen.'
            : vector.immediateDanger >= dangerCutoff
            ? 'Danger signal (${vector.immediateDanger.toStringAsFixed(2)}) met or exceeded $dangerCutoff.'
            : 'Protective order goal (${vector.goalProtectiveOrder.toStringAsFixed(2)}) met or exceeded $goalCutoff.',
        card: safetyCard,
        secondaryCard:
            secondaryCard != null && secondaryCard.id != safetyCard.id
            ? secondaryCard
            : null,
        isSelfHarmCrisis: false,
        resolvedState: safetyState == CivicState.ut ? CivicState.ut : null,
      );
    }

    final CivicState residenceState;
    if (stateOverride != null) {
      residenceState = stateOverride;
    } else if (resTop.prob >= stateConfidenceCutoff &&
        resTop.key != 'unclear') {
      final mapped = _mapStateName(resTop.key);
      if (mapped == null) {
        return StateChoiceResolution(
          vector: vector,
          routingReason:
              'Residence state unmapped (${resTop.key}: ${resTop.prob.toStringAsFixed(2)}).',
          topGuess: resTop.key,
        );
      }
      residenceState = mapped;
    } else {
      return StateChoiceResolution(
        vector: vector,
        routingReason:
            'Residence state unclear (${resTop.key}: ${resTop.prob.toStringAsFixed(2)} < $stateConfidenceCutoff).',
        topGuess: resTop.key,
      );
    }

    final birthTop = vector.birthState.top();
    final CivicState? birthState =
        (birthTop.prob >= stateConfidenceCutoff && birthTop.key != 'unclear')
        ? _mapStateName(birthTop.key)
        : null;

    final hasCourtOrder =
        courtDoneOverride == CourtDoneAnswer.yes ||
        vector.doneCourtOrder >= 0.70;
    final hasDivorceDecree = vector.doneDivorceDecree >= 0.70;
    final hasMarriageCert = vector.doneMarriageCert >= 0.70;

    final hasStateCourtGuide = cardsById.containsKey(
      '${residenceState.code}_adult_name_change',
    );
    final hasStateLicenseGuide = cardsById.containsKey(
      '${residenceState.code}_driver_license_name_update',
    );
    final hasStateDivorceGuide = cardsById.containsKey(
      '${residenceState.code}_divorce_name_restore',
    );
    final hasBirthGuide =
        birthState != null &&
        cardsById.containsKey('${birthState.code}_birth_certificate_amendment');

    final needsDownstream =
        vector.goalLicenseId >= goalCutoff ||
        vector.goalSsn >= goalCutoff ||
        (vector.goalBirthCert >= goalCutoff && hasBirthGuide);

    final courtAmbiguous =
        (hasStateCourtGuide || hasStateLicenseGuide || hasBirthGuide) &&
        courtDoneOverride == null &&
        vector.doneCourtOrder >= 0.20 &&
        vector.doneCourtOrder < 0.70 &&
        !hasDivorceDecree &&
        !hasMarriageCert &&
        needsDownstream;

    if (courtAmbiguous) {
      return TiebreakResolution(
        vector: vector,
        routingReason:
            'Court order status ambiguous (done_court_order = ${vector.doneCourtOrder.toStringAsFixed(2)}).',
        resolvedState: residenceState,
      );
    }

    final orderedCards = <RouteCard>[];
    void addIfPresent(String cardId) {
      final card = cardsById[cardId];
      if (card != null && !orderedCards.any((c) => c.id == card.id)) {
        orderedCards.add(card);
      }
    }

    if (hasDivorceDecree) {
      addIfPresent('${residenceState.code}_divorce_name_restore');
      if (vector.doneSsnUpdate < 0.70 &&
          (hasStateDivorceGuide ||
              vector.goalSsn >= goalCutoff ||
              vector.goalLicenseId >= goalCutoff)) {
        addIfPresent('us_social_security_name_update');
      }
      if (vector.goalLicenseId >= goalCutoff) {
        addIfPresent('${residenceState.code}_driver_license_name_update');
      }
    } else if (hasMarriageCert) {
      if (vector.doneSsnUpdate < 0.70) {
        addIfPresent('us_social_security_name_update');
      }
      if (vector.goalLicenseId >= goalCutoff) {
        addIfPresent('${residenceState.code}_driver_license_name_update');
      }
    } else {
      final needsNameUpdateErrand =
          vector.goalLicenseId >= goalCutoff ||
          vector.goalSsn >= goalCutoff ||
          vector.goalPassport >= goalCutoff ||
          (vector.goalBirthCert >= goalCutoff &&
              vector.missingDocsBarrier < barrierAutoOpenCutoff);
      final needsCourtNameChange =
          vector.goalLegalName >= goalCutoff || needsNameUpdateErrand;

      if (!hasCourtOrder && hasStateCourtGuide && needsCourtNameChange) {
        addIfPresent('${residenceState.code}_adult_name_change');
      }
      if (vector.goalSsn >= goalCutoff ||
          (vector.goalLicenseId >= goalCutoff && hasStateLicenseGuide) ||
          (hasCourtOrder &&
              (vector.goalSsn >= goalCutoff ||
                  vector.goalLicenseId >= goalCutoff ||
                  vector.goalPassport >= goalCutoff))) {
        if (vector.doneSsnUpdate < 0.70) {
          addIfPresent('us_social_security_name_update');
        }
      }
      if (vector.goalLicenseId >= goalCutoff) {
        addIfPresent('${residenceState.code}_driver_license_name_update');
      }
    }

    RouteCard? matchedBirthCard;
    if (vector.goalBirthCert >= goalCutoff && birthState != null) {
      matchedBirthCard =
          cardsById['${birthState.code}_birth_certificate_amendment'];
      if (matchedBirthCard != null) {
        addIfPresent(matchedBirthCard.id);
      }
    }
    if (vector.goalPassport >= goalCutoff) {
      addIfPresent('us_passport_name_update');
    }

    final needsMissingStateStep =
        (!residenceState.isPilotOpen &&
            ((vector.goalLegalName >= goalCutoff &&
                    !hasCourtOrder &&
                    !hasDivorceDecree &&
                    !hasMarriageCert &&
                    !hasStateCourtGuide) ||
                (vector.goalBirthCert >= goalCutoff &&
                    !hasCourtOrder &&
                    !hasDivorceDecree &&
                    !hasStateCourtGuide) ||
                (vector.goalLicenseId >= goalCutoff && !hasStateLicenseGuide) ||
                (hasDivorceDecree && !hasStateDivorceGuide))) ||
        orderedCards.isEmpty;

    final unmappedBirthState =
        vector.goalBirthCert >= goalCutoff && matchedBirthCard == null;

    if (needsMissingStateStep) {
      final federalCards = <RouteCard>[
        ?cardsById['us_social_security_name_update'],
        ?cardsById['us_passport_name_update'],
      ];
      return OutOfScopeResolution(
        vector: vector,
        routingReason:
            'Requested state (${residenceState.name}) is outside Utah and supported preview guides.',
        requestedState: residenceState,
        federalCards: federalCards,
        optionalBirthCard: matchedBirthCard,
        unclearBirthState: unmappedBirthState,
      );
    }

    final stepToday = orderedCards.first;
    final parked = orderedCards.skip(1).toList();

    final notes = <String>[
      if (hasDivorceDecree) 'skipped court petition via divorce decree',
      if (hasMarriageCert) 'skipped court petition via marriage certificate',
      if (hasCourtOrder) 'skipped court petition (order already signed)',
      if (birthState != null &&
          birthState != residenceState &&
          vector.goalBirthCert >= goalCutoff)
        'split residence (${residenceState.name}) and birth state (${birthState.name})',
      if (unmappedBirthState) 'birth state outside covered guides',
      if (vector.feeBarrier >= barrierAutoOpenCutoff) 'auto-opened fee waiver',
      if (vector.privacyPubFear >= barrierAutoOpenCutoff)
        'auto-opened privacy guide',
    ];

    return RoutePassResolution(
      vector: vector,
      routingReason:
          'Assembled ${orderedCards.length}-step Route Pass (${notes.isEmpty ? "standard order" : notes.join(", ")}).',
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
      unmappedBirthState: unmappedBirthState,
    );
  }

  static CivicState? _mapStateName(String key) {
    return switch (key) {
      'utah' => CivicState.ut,
      'idaho' => CivicState.id,
      'montana' => CivicState.mt,
      'wyoming' => CivicState.wy,
      'other' => CivicState.other,
      _ => null,
    };
  }
}
