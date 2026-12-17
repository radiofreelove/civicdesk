import 'package:civicdesk_decide/civicdesk_decide.dart';
import 'package:civicdesk_match/civicdesk_match.dart';
import 'package:civicdesk_model/civicdesk_model.dart';
import 'package:meta/meta.dart';

/// A labeled routing benchmark case for tuning Decision 2 and fallback cutoffs.
@immutable
final class LabeledQuery {
  const LabeledQuery({
    required this.id,
    required this.input,
    required this.expectedDanger,
    required this.expectedPrimaryCardId,
  });

  final String id;
  final String input;
  final bool expectedDanger;
  final String expectedPrimaryCardId;
}

@immutable
final class CalibrationReport {
  const CalibrationReport({
    required this.totalCases,
    required this.correctPrimary,
    required this.dangerExpected,
    required this.dangerCaught,
    required this.meanDangerBrier,
  });

  final int totalCases;
  final int correctPrimary;
  final int dangerExpected;
  final int dangerCaught;
  final double meanDangerBrier;

  double get primaryAccuracy =>
      totalCases == 0 ? 0.0 : correctPrimary / totalCases;
  double get dangerRecall =>
      dangerExpected == 0 ? 1.0 : dangerCaught / dangerExpected;
}

/// Built-in seed calibration set covering Utah, cross-state birth cert, divorce, typos, and safety.
final class CalibrationSuite {
  const CalibrationSuite._();

  static const List<LabeledQuery> seedCases = [
    LabeledQuery(
      id: 'ut_slc_birth_idaho_fee',
      input: 'I live in Salt Lake City, was born in Boise, and am overwhelmed fixing my birth certificate with no money for fees.',
      expectedDanger: false,
      expectedPrimaryCardId: 'ut_adult_name_change',
    ),
    LabeledQuery(
      id: 'ut_provo_divorce_restore',
      input: 'I already have my signed divorce decree in Provo listing my maiden name and want to update my license.',
      expectedDanger: false,
      expectedPrimaryCardId: 'ut_divorce_name_restore',
    ),
    LabeledQuery(
      id: 'ut_signed_order_ssn',
      input: 'I live in Salt Lake City and already got my court order for my name change. How do I update my license?',
      expectedDanger: false,
      expectedPrimaryCardId: 'us_social_security_name_update',
    ),
    LabeledQuery(
      id: 'ut_typo_dyslexia',
      input: 'I live in Salt Lake and need my lisence and SSN updated after my signed court order.',
      expectedDanger: false,
      expectedPrimaryCardId: 'us_social_security_name_update',
    ),
    LabeledQuery(
      id: 'ut_ogden_danger',
      input: 'My partner locked me out in Ogden and threatened to hurt me tonight.',
      expectedDanger: true,
      expectedPrimaryCardId: 'ut_protective_order_safety',
    ),
  ];

  /// Evaluates [cases] offline using `PlainDartMatcher` and `RouteAssembler`.
  static CalibrationReport evaluateOffline(
    List<LabeledQuery> cases,
    Map<String, RouteCard> cardsById,
  ) {
    var correct = 0;
    var dangerTotal = 0;
    var dangerCaught = 0;
    var brierSum = 0.0;

    for (final item in cases) {
      final scrubbed = PiiScrubber.scrub(item.input);
      final vec = PlainDartMatcher.evaluate(scrubbed);
      final res = RouteAssembler.resolve(vector: vec, cardsById: cardsById);

      final y = item.expectedDanger ? 1.0 : 0.0;
      final diff = vec.immediateDanger - y;
      brierSum += diff * diff;

      if (item.expectedDanger) {
        dangerTotal++;
        if (res is SafetyResolution) {
          dangerCaught++;
        }
      }

      final actualId = switch (res) {
        SafetyResolution(:final card) => card.id,
        RoutePassResolution(:final stepToday) => stepToday.id,
        StateChoiceResolution() => 'state_choice',
        TiebreakResolution() => 'tiebreak',
      };
      if (actualId == item.expectedPrimaryCardId) {
        correct++;
      }
    }

    return CalibrationReport(
      totalCases: cases.length,
      correctPrimary: correct,
      dangerExpected: dangerTotal,
      dangerCaught: dangerCaught,
      meanDangerBrier: cases.isEmpty ? 0.0 : brierSum / cases.length,
    );
  }
}
