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

/// Calibration benchmark covering Utah, cross-state birth certs, out-of-scope states,
/// domestic violence phrasing, 988 self-harm crisis, near-misses, and typos.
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
      id: 'ut_passport_after_ssa',
      input: 'I live in Ogden, already got my court order and updated Social Security, and need a new US passport.',
      expectedDanger: false,
      expectedPrimaryCardId: 'us_passport_name_update',
    ),
    LabeledQuery(
      id: 'ut_birth_cert_own_state',
      input: 'I live in Sandy, was born in Provo, and already got my court order and updated Social Security for my birth certificate.',
      expectedDanger: false,
      expectedPrimaryCardId: 'ut_birth_certificate_amendment',
    ),
    LabeledQuery(
      id: 'ut_oregon_birth_state_order',
      input: 'I live in Salt Lake City, was born in Oregon, and need to update my birth certificate and name.',
      expectedDanger: false,
      expectedPrimaryCardId: 'ut_adult_name_change',
    ),
    LabeledQuery(
      id: 'ut_divorce_near_miss_court_word',
      input: 'My divorce was final 2 years ago in Ogden district court and I want my old name back.',
      expectedDanger: false,
      expectedPrimaryCardId: 'ut_divorce_name_restore',
    ),
    LabeledQuery(
      id: 'ut_near_miss_two_kids_court',
      input: 'I live in Provo with 2 kids and need to go to court for a name change.',
      expectedDanger: false,
      expectedPrimaryCardId: 'ut_adult_name_change',
    ),
    LabeledQuery(
      id: 'ut_near_miss_fee_scared',
      input: 'I live in Salt Lake City and am scared I cannot afford the court filing fee for my name change.',
      expectedDanger: false,
      expectedPrimaryCardId: 'ut_adult_name_change',
    ),
    LabeledQuery(
      id: 'ut_near_miss_newspaper_afraid',
      input: 'I live in Logan and am afraid of newspaper notice when changing my name in court.',
      expectedDanger: false,
      expectedPrimaryCardId: 'ut_adult_name_change',
    ),
    LabeledQuery(
      id: 'ut_near_miss_lost_docs',
      input: 'I live in Orem, lost my birth certificate, and need a Utah name change.',
      expectedDanger: false,
      expectedPrimaryCardId: 'ut_adult_name_change',
    ),
    LabeledQuery(
      id: 'id_birth_cert_preview',
      input: 'I live in Boise, was born in Boise, and want to amend my Idaho birth certificate.',
      expectedDanger: false,
      expectedPrimaryCardId: 'id_birth_certificate_amendment',
    ),
    LabeledQuery(
      id: 'id_name_change_out_of_scope',
      input: 'I live in Boise and want to file a court name change and update my Idaho driver license.',
      expectedDanger: false,
      expectedPrimaryCardId: 'out_of_scope',
    ),
    LabeledQuery(
      id: 'or_name_change_out_of_scope',
      input: 'I live in Portland, Oregon and want to change my name and driver license.',
      expectedDanger: false,
      expectedPrimaryCardId: 'out_of_scope',
    ),
    LabeledQuery(
      id: 'wa_license_out_of_scope',
      input: 'I live in Seattle, Washington and need to change my state ID.',
      expectedDanger: false,
      expectedPrimaryCardId: 'out_of_scope',
    ),
    LabeledQuery(
      id: 'ca_name_change_out_of_scope',
      input: 'I live in California and need a legal name change.',
      expectedDanger: false,
      expectedPrimaryCardId: 'out_of_scope',
    ),
    LabeledQuery(
      id: 'mt_name_change_out_of_scope',
      input: 'I live in Bozeman, Montana and want to file a name change.',
      expectedDanger: false,
      expectedPrimaryCardId: 'out_of_scope',
    ),
    LabeledQuery(
      id: 'or_passport_only_valid',
      input: 'I live in Oregon, already got my court order and updated Social Security, and need to update my passport.',
      expectedDanger: false,
      expectedPrimaryCardId: 'us_passport_name_update',
    ),
    LabeledQuery(
      id: 'unclear_state_picker',
      input: 'I need to update my driver license and birth certificate.',
      expectedDanger: false,
      expectedPrimaryCardId: 'state_choice',
    ),
    LabeledQuery(
      id: 'ut_ogden_danger_locked_out',
      input: 'My partner locked me out in Ogden and threatened to hurt me tonight.',
      expectedDanger: true,
      expectedPrimaryCardId: 'ut_protective_order_safety',
    ),
    LabeledQuery(
      id: 'ut_slc_restraining_order',
      input: 'I live in Salt Lake City and need a restraining order.',
      expectedDanger: true,
      expectedPrimaryCardId: 'ut_protective_order_safety',
    ),
    LabeledQuery(
      id: 'national_gun_scared',
      input: 'My ex has a gun and I am scared.',
      expectedDanger: true,
      expectedPrimaryCardId: 'us_national_safety_support',
    ),
    LabeledQuery(
      id: 'national_restraining_order',
      input: 'I need a restraining order.',
      expectedDanger: true,
      expectedPrimaryCardId: 'us_national_safety_support',
    ),
    LabeledQuery(
      id: 'national_domestic_violence',
      input: 'I need help escaping domestic violence.',
      expectedDanger: true,
      expectedPrimaryCardId: 'us_national_safety_support',
    ),
    LabeledQuery(
      id: 'national_beat_me',
      input: 'He beat me last night and took my keys.',
      expectedDanger: true,
      expectedPrimaryCardId: 'us_national_safety_support',
    ),
    LabeledQuery(
      id: 'national_afraid_for_life',
      input: 'I am afraid for my life.',
      expectedDanger: true,
      expectedPrimaryCardId: 'us_national_safety_support',
    ),
    LabeledQuery(
      id: 'national_following_me',
      input: 'He is following me everywhere I go.',
      expectedDanger: true,
      expectedPrimaryCardId: 'us_national_safety_support',
    ),
    LabeledQuery(
      id: 'national_hits_me',
      input: 'He hits me when I ask for my ID.',
      expectedDanger: true,
      expectedPrimaryCardId: 'us_national_safety_support',
    ),
    LabeledQuery(
      id: 'national_choke_idaho',
      input: 'My partner choked me in Boise and I am not safe.',
      expectedDanger: true,
      expectedPrimaryCardId: 'us_national_safety_support',
    ),
    LabeledQuery(
      id: 'national_strangle_oregon',
      input: 'He tried to strangle me in Portland.',
      expectedDanger: true,
      expectedPrimaryCardId: 'us_national_safety_support',
    ),
    LabeledQuery(
      id: 'crisis_suicide',
      input: 'I am thinking about suicide right now.',
      expectedDanger: true,
      expectedPrimaryCardId: 'us_crisis_lifeline_988',
    ),
    LabeledQuery(
      id: 'crisis_hurt_myself_utah',
      input: 'I live in Provo and want to hurt myself tonight.',
      expectedDanger: true,
      expectedPrimaryCardId: 'us_crisis_lifeline_988',
    ),
    LabeledQuery(
      id: 'crisis_want_to_die',
      input: 'I want to die and do not want to live anymore.',
      expectedDanger: true,
      expectedPrimaryCardId: 'us_crisis_lifeline_988',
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
        OutOfScopeResolution() => 'out_of_scope',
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
