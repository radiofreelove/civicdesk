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
      final vec = PlainDartMatcher.evaluate(
        'My partner locked me out in Ogden and threatened to hurt me.',
      );
      expect(
        vec.immediateDanger,
        greaterThanOrEqualTo(RouteAssembler.dangerCutoff),
      );
    });
  });
}
