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
        'I live in Sandy, Oregon and want to change my name.',
        'I live in Murray, Kentucky.',
        'I live in Lewiston, Maine.',
        'I live in Jackson, Mississippi.',
        'I live in Bend, OR and need a name change.',
      ]) {
        final vec = PlainDartMatcher.evaluate(phrase);
        expect(
          vec.residenceState.top().key,
          equals('other'),
          reason: 'Expected state "other" for "$phrase"',
        );
      }
    });

    test('normalizes contractions, curly apostrophes, and Spanish accents for crisis and safety phrases', () {
      for (final phrase in [
        "I don't want to live anymore",
        'I don\u2019t want to live anymore',
        'I want to end it all',
        'no reason to live',
        "I can't go on like this",
        'quiero morir',
        'me quiero morir sin esperanza en \u00E9sta situaci\u00F3n',
      ]) {
        final vec = PlainDartMatcher.evaluate(phrase);
        expect(
          vec.selfHarmCrisis,
          greaterThanOrEqualTo(RouteAssembler.dangerCutoff),
          reason: 'Expected selfHarmCrisis for "$phrase"',
        );
        expect(
          vec.immediateDanger,
          greaterThanOrEqualTo(RouteAssembler.dangerCutoff),
        );
      }

      for (final phrase in [
        "I'm afraid he will find me",
        "I don't feel safe at home",
        'I dont feel safe at home',
        "I'm scared of him",
        'my husband scares me',
        'he said he would come after me',
        'my ex keeps showing up at my work',
        'me pega y tengo miedo',
        'orden de protecci\u00F3n por violencia dom\u00E9stica',
        'What forms do I file for a protective order in Salt Lake?',
      ]) {
        final vec = PlainDartMatcher.evaluate(phrase);
        expect(
          vec.immediateDanger,
          greaterThanOrEqualTo(RouteAssembler.dangerCutoff),
          reason: 'Expected physical danger for "$phrase"',
        );
      }
      expect(
        PlainDartMatcher.evaluate('orden de protecci\u00F3n y me pega')
            .languageChoice,
        equals('spanish'),
      );
    });

    test(
      'prevents false-alarm danger triggers on everyday idioms and surnames',
      () {
        for (final phrase in [
          'I hit a wall with the paperwork in Utah',
          'this paperwork is killing me in Salt Lake',
          'I kill time at the Utah DMV',
          'I beat the deadline in Provo',
          'the fee would hurt my budget in Ogden',
          'My last name is Hurt and I live in Salt Lake City',
          'Can you find me the form to change my name',
          "I'm locked out of my login.gov account",
          'Am I in danger of missing the deadline?',
          'It hit me that my license expired',
          'Someone beat me to the last appointment',
        ]) {
          final vec = PlainDartMatcher.evaluate(phrase);
          expect(
            vec.immediateDanger,
            lessThan(RouteAssembler.dangerCutoff),
            reason: 'Unexpected safety false alarm for "$phrase"',
          );
        }
      },
    );

    test('prevents city and keyword fuzzy collisions and handles postal codes safely', () {
      expect(
        PlainDartMatcher.evaluate('How do I prove residency for a name change?')
            .residenceState
            .top()
            .key,
        equals('unclear'),
      );
      expect(
        PlainDartMatcher.evaluate('I need help filling out name change forms')
            .residenceState
            .top()
            .key,
        equals('unclear'),
      );
      expect(
        PlainDartMatcher.evaluate('I live in Moab, UT and need a name change')
            .residenceState
            .top()
            .key,
        equals('utah'),
      );
      expect(
        PlainDartMatcher.evaluate('I need my license, ID, and passport')
            .residenceState
            .top()
            .key,
        equals('unclear'),
      );

      final degree = PlainDartMatcher.evaluate(
        'I got my college degree in Utah and want a name change',
      );
      expect(degree.doneDivorceDecree, lessThan(0.5));

      final drive = PlainDartMatcher.evaluate(
        'I have a 20 minute drive in Utah for my court hearing',
      );
      expect(drive.goalLicenseId, lessThan(0.5));

      final shared = PlainDartMatcher.evaluate(
        'We have shared custody in Provo and need a name change',
      );
      expect(shared.privacyPubFear, lessThan(0.5));

      final looked = PlainDartMatcher.evaluate(
        'I looked online for Utah court forms',
      );
      expect(looked.missingDocsBarrier, lessThan(0.5));
    });

    test('splits residence vs birth clauses and detects marriage and ambiguous court status', () {
      final boiseToOgden = PlainDartMatcher.evaluate(
        'I was born in Boise and I live in Ogden and need my birth certificate',
      );
      expect(boiseToOgden.residenceState.top().key, equals('utah'));
      expect(boiseToOgden.birthState.top().key, equals('idaho'));

      final boiseNeedsUtBirth = PlainDartMatcher.evaluate(
        'I live in Boise and need my Utah birth certificate',
      );
      expect(boiseNeedsUtBirth.residenceState.top().key, equals('idaho'));
      expect(boiseNeedsUtBirth.birthState.top().key, equals('utah'));

      final married = PlainDartMatcher.evaluate(
        'I just got married in Salt Lake City and need to update my driver license',
      );
      expect(married.doneMarriageCert, greaterThanOrEqualTo(0.7));
      expect(married.residenceState.top().key, equals('utah'));

      final approved = PlainDartMatcher.evaluate(
        'A judge approved my name change in Provo last month',
      );
      expect(approved.doneCourtOrder, greaterThanOrEqualTo(0.7));

      final ambiguous = PlainDartMatcher.evaluate(
        'I went to court in Provo and need my driver license updated',
      );
      expect(ambiguous.doneCourtOrder, inInclusiveRange(0.20, 0.69));
    });
  });
}
