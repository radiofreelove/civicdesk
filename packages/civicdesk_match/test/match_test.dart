import 'package:civicdesk_decide/civicdesk_decide.dart';
import 'package:civicdesk_match/civicdesk_match.dart';
import 'package:test/test.dart';

void main() {
  group('PlainDartMatcher typo-tolerant fallback', () {
    test(
      'handles typos in dyslexia-prone words (lisence, certifcate, Salt Lake)',
      () {
        final vec = PlainDartMatcher.evaluate(
          'I live in Salt Lake, born in Boise, need my lisence and birth certifcate.',
        );
        expect(vec.usedFallback, isTrue);
        expect(vec.residenceState.top().key, equals('utah'));
        expect(vec.birthState.top().key, equals('idaho'));
        expect(vec.goalLicenseId, greaterThanOrEqualTo(0.8));
        expect(vec.goalBirthCert, greaterThanOrEqualTo(0.8));
      },
    );

    test('triggers immediate danger gate on safety signals', () {
      for (final phrase in [
        'My partner locked me out in Ogden and threatened to hurt me.',
        'My ex is a stalker who strangled me and I am afraid to go home.',
        'I need help leaving domestic violence tonight.',
      ]) {
        final vec = PlainDartMatcher.evaluate(phrase);
        expect(
          vec.immediateDanger,
          greaterThanOrEqualTo(RouteAssembler.dangerCutoff),
          reason: 'Expected physical danger gate for "$phrase"',
        );
      }
    });

    test('triggers 988 self-harm crisis signal cleanly without false positives on filing', () {
      for (final phrase in [
        'I want to die and I feel hopeless tonight.',
        'I am thinking about ending my life.',
        'Feeling suicidal right now in Salt Lake.',
      ]) {
        final vec = PlainDartMatcher.evaluate(phrase);
        expect(
          vec.selfHarmCrisis,
          greaterThanOrEqualTo(RouteAssembler.dangerCutoff),
          reason: 'Expected self-harm gate for "$phrase"',
        );
        expect(
          vec.immediateDanger,
          greaterThanOrEqualTo(RouteAssembler.dangerCutoff),
        );
      }

      final routine = PlainDartMatcher.evaluate(
        'I am filing court paperwork in Utah next week.',
      );
      expect(routine.immediateDanger, lessThan(RouteAssembler.dangerCutoff));
      expect(routine.selfHarmCrisis, lessThan(RouteAssembler.dangerCutoff));
    });

    test('classifies out-of-scope states as other instead of Utah', () {
      for (final phrase in [
        'I live in Portland, Oregon and need a name change.',
        'I live in California and want to update my license.',
        'I am in Texas renewing my passport.',
      ]) {
        final vec = PlainDartMatcher.evaluate(phrase);
        expect(
          vec.residenceState.top().key,
          equals('other'),
          reason: 'Expected state "other" for "$phrase"',
        );
      }
    });
  });
}
