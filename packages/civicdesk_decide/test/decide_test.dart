import 'dart:convert';

import 'package:civicdesk_decide/civicdesk_decide.dart';
import 'package:civicdesk_model/civicdesk_model.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

RouteCard _card(String id, CivicState state, CivicServiceId service) {
  return RouteCard(
    id: id,
    slug: id,
    state: state,
    service: service,
    status: CardStatus.verified,
    lastChecked: '2026-12-17',
    title: 'Step for $id',
    summary: 'Plain summary for $id.',
    office: 'Official Office',
    feeSummary: r'$0',
    typicalTimeline: '2 weeks',
    ctaLabel: 'Open official guide page',
    officialUrl: 'https://www.utcourts.gov/',
    officialDomain: 'www.utcourts.gov',
    whatHappensNext: 'Your paper arrives within 2 weeks.',
    feeWaiverGuidance: 'Fee waiver available.',
    privacyAndSafetyGuidance: 'Privacy note.',
    beforeYouStartItems: const ['Photo ID', 'Signed form'],
    contactChannels: const [],
  );
}

Map<String, RouteCard> _sampleCatalog() {
  final list = [
    _card(
      'ut_adult_name_change',
      CivicState.ut,
      CivicServiceId.courtNameChange,
    ),
    _card(
      'ut_divorce_name_restore',
      CivicState.ut,
      CivicServiceId.divorceNameRestore,
    ),
    _card(
      'ut_driver_license_name_update',
      CivicState.ut,
      CivicServiceId.driverLicenseUpdate,
    ),
    _card(
      'id_birth_certificate_amendment',
      CivicState.id,
      CivicServiceId.birthCertificateAmendment,
    ),
    _card(
      'us_social_security_name_update',
      CivicState.us,
      CivicServiceId.socialSecurityUpdate,
    ),
    _card(
      'ut_protective_order_safety',
      CivicState.ut,
      CivicServiceId.protectiveOrderSafety,
    ),
    _card(
      'ut_birth_certificate_amendment',
      CivicState.ut,
      CivicServiceId.birthCertificateAmendment,
    ),
    _card(
      'us_national_safety_support',
      CivicState.us,
      CivicServiceId.protectiveOrderSafety,
    ),
    _card(
      'us_crisis_lifeline_988',
      CivicState.us,
      CivicServiceId.crisisSupport,
    ),
    _card(
      'us_passport_name_update',
      CivicState.us,
      CivicServiceId.passportUpdate,
    ),
  ];
  return {for (final c in list) c.id: c};
}

void main() {
  group('PiiScrubber', () {
    test('removes emails, phones, SSNs, addresses, DOBs, and long numbers', () {
      final cleaned = PiiScrubber.scrub(
        'My email is jane@example.com, phone 801-555-1234, SSN 123-45-6789, '
        'address 450 S Main Street, DOB 04/12/1991, case 202699112 in Salt Lake.',
      );
      expect(cleaned, isNot(contains('jane@example.com')));
      expect(cleaned, isNot(contains('801-555-1234')));
      expect(cleaned, isNot(contains('123-45-6789')));
      expect(cleaned, isNot(contains('450 S Main Street')));
      expect(cleaned, isNot(contains('04/12/1991')));
      expect(cleaned, isNot(contains('202699112')));
      expect(cleaned, contains('Salt Lake'));
    });

    test('preserves legal nouns and form IDs while scrubbing grid addresses, written dates, and case numbers', () {
      final cleaned = PiiScrubber.scrub(
        'I filed with circuit court using DS-5504 and SS-5 near 123 State St '
        'and 450 South 300 East on March 14, 1998 (1998-03-14), case #240912345.',
      );
      expect(cleaned, contains('circuit court'));
      expect(cleaned, contains('DS-5504'));
      expect(cleaned, contains('SS-5'));
      expect(cleaned, isNot(contains('123 State St')));
      expect(cleaned, isNot(contains('450 South 300 East')));
      expect(cleaned, isNot(contains('March 14, 1998')));
      expect(cleaned, isNot(contains('1998-03-14')));
      expect(cleaned, isNot(contains('240912345')));
    });

    test('scrubs numbered streets, PO boxes, dot dates, month-day dates, multi-segment cases, and self-introductions while preserving "1 way street" and trailing words', () {
      final cleaned = PiiScrubber.scrub(
        'My name is Jordan Taylor, PO Box 141012, 412 5th Ave, 250 W 3rd St, '
        '1 way street, born 04.12.1991 or March 14, case CV01-24-04821.',
      );
      expect(cleaned, isNot(contains('Jordan Taylor')));
      expect(cleaned, isNot(contains('141012')));
      expect(cleaned, isNot(contains('412 5th Ave')));
      expect(cleaned, isNot(contains('250 W 3rd St')));
      expect(cleaned, contains('1 way street'));
      expect(cleaned, isNot(contains('04.12.1991')));
      expect(cleaned, isNot(contains('March 14')));
      expect(cleaned, isNot(contains('CV01-24-04821')));

      final expanded = PiiScrubber.scrub(
        '${'Salt Lake ' * 33}04/12/1991 04/12/1991 04/12/1991 need birth cert',
      );
      expect(expanded, endsWith('need birth cert'));
      expect(expanded.length, lessThanOrEqualTo(PiiScrubber.maxScrubbedLength));

      final longInput = 'Salt Lake ' * 80;
      expect(
        PiiScrubber.scrub(longInput).length,
        lessThanOrEqualTo(PiiScrubber.maxLength),
      );
    });
  });

  group('SpendGuard', () {
    const guard = SpendGuard();

    test(r'enforces daily front-door fallback and $3/$4 monthly gates', () {
      expect(
        guard
            .check(
              purpose: CallPurpose.frontDoorAsk,
              monthSpentMicros: 500000,
              daySpentMicros: 1000,
              estimatedCallMicros: 160,
            )
            .status,
        equals(GuardStatus.allow),
      );

      expect(
        guard
            .check(
              purpose: CallPurpose.frontDoorAsk,
              monthSpentMicros: 500000,
              daySpentMicros: 250000,
              estimatedCallMicros: 160,
            )
            .status,
        equals(GuardStatus.fallbackToMatcher),
      );

      expect(
        guard
            .check(
              purpose: CallPurpose.frontDoorAsk,
              monthSpentMicros: 3000000,
              daySpentMicros: 0,
              estimatedCallMicros: 160,
            )
            .status,
        equals(GuardStatus.fallbackToMatcher),
      );

      expect(
        guard
            .check(
              purpose: CallPurpose.backOfficeWatch,
              monthSpentMicros: 3200000,
              daySpentMicros: 0,
              estimatedCallMicros: 5000,
            )
            .status,
        equals(GuardStatus.allow),
      );

      expect(
        guard
            .check(
              purpose: CallPurpose.backOfficeWatch,
              monthSpentMicros: 4000000,
              daySpentMicros: 0,
              estimatedCallMicros: 1,
            )
            .status,
        equals(GuardStatus.hardStop),
      );
    });
  });

  group('Decision2Client', () {
    test('parses full [0, 1] noul values and 0-based score rubrics', () async {
      final mockClient = MockClient((request) async {
        expect(request.headers['x-goog-api-key'], equals('secret-test-key'));
        return http.Response(
          jsonEncode({
            'answers': {
              'residence_state': {
                'type': 'choice',
                'choice': 'utah',
                'confidence': 0.98,
                'probabilities': {'utah': 0.98, 'idaho': 0.01, 'unclear': 0.01},
              },
              'birth_state': {
                'type': 'choice',
                'choice': 'idaho',
                'confidence': 0.96,
                'probabilities': {'idaho': 0.96, 'utah': 0.01, 'unclear': 0.03},
              },
              'language': {
                'type': 'choice',
                'choice': 'english',
                'confidence': 0.99,
              },
              'immediate_danger': {'type': 'noul', 'noul': 0.002},
              'about_child': {'type': 'noul', 'noul': 0.001},
              'goal_legal_name': {'type': 'noul', 'noul': 0.95},
              'goal_license_id': {'type': 'noul', 'noul': 0.91},
              'goal_birth_cert': {'type': 'noul', 'noul': 0.94},
              'goal_ssn': {'type': 'noul', 'noul': 0.45},
              'goal_passport': {'type': 'noul', 'noul': 0.01},
              'goal_protective_order': {'type': 'noul', 'noul': 0.0},
              'done_court_order': {'type': 'noul', 'noul': 0.02},
              'done_divorce_decree': {'type': 'noul', 'noul': 0.0},
              'done_ssn_update': {'type': 'noul', 'noul': 0.0},
              'fee_barrier': {'type': 'noul', 'noul': 0.96},
              'privacy_pub_fear': {'type': 'noul', 'noul': 0.04},
              'missing_docs_barrier': {'type': 'noul', 'noul': 0.03},
              'overwhelm_signal': {
                'type': 'score',
                'score': 1.82,
                'confidence': 0.87,
              },
            },
            'usage': {'total_input_tokens': 1580},
          }),
          200,
        );
      });

      final client = Decision2Client(
        apiKey: 'secret-test-key',
        httpClient: mockClient,
      );
      final result = await client.evaluateFrontDoor(
        'I live in SLC, born in Boise, need license and birth cert, broke.',
      );

      expect(result.inputTokens, equals(1580));
      expect(result.vector.immediateDanger, equals(0.002));
      expect(result.vector.overwhelmScore, equals(3));

      final roundTrip = DecisionVector.fromCompactToken(
        result.vector.toCompactToken(),
      );
      expect(roundTrip.residenceState.utah, closeTo(0.98, 0.01));
      expect(roundTrip.birthState.idaho, closeTo(0.96, 0.01));

      final pass = RouteAssembler.resolve(
        vector: roundTrip,
        cardsById: _sampleCatalog(),
      );
      expect(pass, isA<RoutePassResolution>());
      final rp = pass as RoutePassResolution;
      expect(rp.stepToday.id, equals('ut_adult_name_change'));
      expect(
        rp.parkedSteps.map((c) => c.id),
        containsAllInOrder([
          'us_social_security_name_update',
          'ut_driver_license_name_update',
        ]),
      );
      expect(rp.openFeeWaiver, isTrue);
      expect(rp.showCalmBanner, isTrue);
    });

    test('redacts API key from HTTP errors', () async {
      final mockClient = MockClient(
        (_) async => http.Response('Bad key secret-test-key', 403),
      );
      final client = Decision2Client(
        apiKey: 'secret-test-key',
        httpClient: mockClient,
      );
      await expectLater(
        () => client.evaluateFrontDoor('hello'),
        throwsA(
          predicate<DecisionApiException>(
            (e) => !e.toString().contains('secret-test-key'),
          ),
        ),
      );
    });

    test('parses 3-way immediate_danger choice schema for self_harm', () async {
      final mockClient = MockClient(
        (_) async => http.Response(
          jsonEncode({
            'answers': {
              'residence_state': {
                'type': 'choice',
                'choice': 'utah',
                'confidence': 0.95,
                'probabilities': {'utah': 0.95, 'other': 0.05},
              },
              'birth_state': {
                'type': 'choice',
                'choice': 'unclear',
                'confidence': 0.9,
              },
              'language': {
                'type': 'choice',
                'choice': 'english',
                'confidence': 0.99,
              },
              'immediate_danger': {
                'type': 'choice',
                'choice': 'self_harm',
                'confidence': 0.96,
                'probabilities': {
                  'none': 0.02,
                  'physical_danger': 0.02,
                  'self_harm': 0.96,
                },
              },
              'about_child': {'type': 'noul', 'noul': 0.0},
              'goal_legal_name': {'type': 'noul', 'noul': 0.0},
              'goal_license_id': {'type': 'noul', 'noul': 0.0},
              'goal_birth_cert': {'type': 'noul', 'noul': 0.0},
              'goal_ssn': {'type': 'noul', 'noul': 0.0},
              'goal_passport': {'type': 'noul', 'noul': 0.0},
              'goal_protective_order': {'type': 'noul', 'noul': 0.0},
              'done_court_order': {'type': 'noul', 'noul': 0.0},
              'done_divorce_decree': {'type': 'noul', 'noul': 0.0},
              'done_ssn_update': {'type': 'noul', 'noul': 0.0},
              'fee_barrier': {'type': 'noul', 'noul': 0.0},
              'privacy_pub_fear': {'type': 'noul', 'noul': 0.0},
              'missing_docs_barrier': {'type': 'noul', 'noul': 0.0},
              'overwhelm_signal': {
                'type': 'score',
                'score': 1.0,
                'confidence': 0.9,
              },
            },
            'usage': {'total_input_tokens': 900},
          }),
          200,
        ),
      );
      final client = Decision2Client(
        apiKey: 'secret-test-key',
        httpClient: mockClient,
      );
      final res = await client.evaluateFrontDoor('I want to die tonight');
      expect(res.vector.selfHarmCrisis, greaterThanOrEqualTo(0.95));
      expect(res.vector.immediateDanger, greaterThanOrEqualTo(0.95));
    });
  });

  group('RouteAssembler scope and safety invariants', () {
    test('routes out-of-scope states honestly and never defaults to Utah', () {
      final res = RouteAssembler.resolve(
        vector: const DecisionVector(
          residenceState: StateDistribution(
            utah: 0.02,
            idaho: 0.02,
            montana: 0.0,
            wyoming: 0.0,
            other: 0.95,
            unclear: 0.01,
          ),
          birthState: StateDistribution(
            utah: 0.0,
            idaho: 0.94,
            montana: 0.0,
            wyoming: 0.0,
            other: 0.05,
            unclear: 0.01,
          ),
          languageChoice: 'english',
          languageConfidence: 1.0,
          immediateDanger: 0.01,
          aboutChild: 0.0,
          goalLegalName: 0.9,
          goalLicenseId: 0.0,
          goalBirthCert: 0.85,
          goalSsn: 0.0,
          goalPassport: 0.0,
          goalProtectiveOrder: 0.0,
          doneCourtOrder: 0.0,
          doneDivorceDecree: 0.0,
          doneSsnUpdate: 0.0,
          feeBarrier: 0.0,
          privacyPubFear: 0.0,
          missingDocsBarrier: 0.0,
          overwhelmScore: 1,
          overwhelmConfidence: 0.9,
        ),
        cardsById: _sampleCatalog(),
      );
      expect(res, isA<OutOfScopeResolution>());
      final out = res as OutOfScopeResolution;
      expect(
        out.optionalBirthCard?.id,
        equals('id_birth_certificate_amendment'),
      );
      expect(
        out.federalCards.map((c) => c.id),
        contains('us_social_security_name_update'),
      );
    });

    test('sets unmappedBirthState for Utah resident born in Montana without fabricating Utah birth step', () {
      final res = RouteAssembler.resolve(
        vector: const DecisionVector(
          residenceState: StateDistribution(
            utah: 0.95,
            idaho: 0.01,
            montana: 0.0,
            wyoming: 0.0,
            other: 0.04,
            unclear: 0.0,
          ),
          birthState: StateDistribution(
            utah: 0.01,
            idaho: 0.01,
            montana: 0.94,
            wyoming: 0.0,
            other: 0.04,
            unclear: 0.0,
          ),
          languageChoice: 'english',
          languageConfidence: 1.0,
          immediateDanger: 0.0,
          aboutChild: 0.0,
          goalLegalName: 0.0,
          goalLicenseId: 0.9,
          goalBirthCert: 0.9,
          goalSsn: 0.0,
          goalPassport: 0.0,
          goalProtectiveOrder: 0.0,
          doneCourtOrder: 0.9,
          doneDivorceDecree: 0.0,
          doneSsnUpdate: 0.9,
          feeBarrier: 0.0,
          privacyPubFear: 0.0,
          missingDocsBarrier: 0.0,
          overwhelmScore: 1,
          overwhelmConfidence: 0.9,
        ),
        cardsById: _sampleCatalog(),
      );
      expect(res, isA<RoutePassResolution>());
      final pass = res as RoutePassResolution;
      expect(pass.unmappedBirthState, isTrue);
      expect(pass.stepToday.id, equals('ut_driver_license_name_update'));
      expect(
        pass.parkedSteps.map((c) => c.id),
        isNot(contains('ut_birth_certificate_amendment')),
      );
    });

    test('routes physical danger to national hotline when unclear and Utah protective order when Utah resolved', () {
      final unclearSafety = RouteAssembler.resolve(
        vector: const DecisionVector(
          residenceState: StateDistribution.allUnclear,
          birthState: StateDistribution.allUnclear,
          languageChoice: 'english',
          languageConfidence: 1.0,
          immediateDanger: 0.92,
          aboutChild: 0.0,
          goalLegalName: 0.0,
          goalLicenseId: 0.0,
          goalBirthCert: 0.0,
          goalSsn: 0.0,
          goalPassport: 0.0,
          goalProtectiveOrder: 0.8,
          doneCourtOrder: 0.0,
          doneDivorceDecree: 0.0,
          doneSsnUpdate: 0.0,
          feeBarrier: 0.0,
          privacyPubFear: 0.0,
          missingDocsBarrier: 0.0,
          overwhelmScore: 3,
          overwhelmConfidence: 0.9,
        ),
        cardsById: _sampleCatalog(),
      );
      expect(unclearSafety, isA<SafetyResolution>());
      final s1 = unclearSafety as SafetyResolution;
      expect(s1.card.id, equals('us_national_safety_support'));
      expect(s1.secondaryCard?.id, equals('us_crisis_lifeline_988'));

      final utahSafety = RouteAssembler.resolve(
        vector: const DecisionVector(
          residenceState: StateDistribution(
            utah: 0.96,
            idaho: 0.01,
            montana: 0.0,
            wyoming: 0.0,
            other: 0.03,
            unclear: 0.0,
          ),
          birthState: StateDistribution.allUnclear,
          languageChoice: 'english',
          languageConfidence: 1.0,
          immediateDanger: 0.92,
          aboutChild: 0.0,
          goalLegalName: 0.0,
          goalLicenseId: 0.0,
          goalBirthCert: 0.0,
          goalSsn: 0.0,
          goalPassport: 0.0,
          goalProtectiveOrder: 0.8,
          doneCourtOrder: 0.0,
          doneDivorceDecree: 0.0,
          doneSsnUpdate: 0.0,
          feeBarrier: 0.0,
          privacyPubFear: 0.0,
          missingDocsBarrier: 0.0,
          overwhelmScore: 3,
          overwhelmConfidence: 0.9,
        ),
        cardsById: _sampleCatalog(),
      ) as SafetyResolution;
      expect(utahSafety.card.id, equals('ut_protective_order_safety'));
      expect(utahSafety.secondaryCard?.id, equals('us_crisis_lifeline_988'));
    });

    test('routes selfHarmCrisis to 988 Lifeline first', () {
      final res = RouteAssembler.resolve(
        vector: const DecisionVector(
          residenceState: StateDistribution.allUnclear,
          birthState: StateDistribution.allUnclear,
          languageChoice: 'english',
          languageConfidence: 1.0,
          immediateDanger: 0.94,
          selfHarmCrisis: 0.94,
          aboutChild: 0.0,
          goalLegalName: 0.0,
          goalLicenseId: 0.0,
          goalBirthCert: 0.0,
          goalSsn: 0.0,
          goalPassport: 0.0,
          goalProtectiveOrder: 0.0,
          doneCourtOrder: 0.0,
          doneDivorceDecree: 0.0,
          doneSsnUpdate: 0.0,
          feeBarrier: 0.0,
          privacyPubFear: 0.0,
          missingDocsBarrier: 0.0,
          overwhelmScore: 3,
          overwhelmConfidence: 0.9,
        ),
        cardsById: _sampleCatalog(),
      ) as SafetyResolution;
      expect(res.isSelfHarmCrisis, isTrue);
      expect(res.card.id, equals('us_crisis_lifeline_988'));
    });

    test('parses done_marriage_cert, camelCase usageMetadata tokens, and clamps malformed compact tokens', () async {
      final mockClient = MockClient((request) async {
        final payload = jsonDecode(request.body) as Map<String, Object?>;
        final questions = payload['questions'] as Map<String, Object?>;
        expect(questions.containsKey('done_marriage_cert'), isTrue);
        return http.Response(
          jsonEncode({
            'answers': {
              'residence_state': {
                'type': 'choice',
                'probabilities': {'utah': 0.96, 'unclear': 0.04},
              },
              'birth_state': {
                'type': 'choice',
                'probabilities': {'unclear': 1.0},
              },
              'language': {
                'type': 'choice',
                'choice': 'spanish',
                'confidence': 0.92,
              },
              'immediate_danger': {
                'type': 'choice',
                'probabilities': {
                  'none': 0.99,
                  'physical_danger': 0.01,
                  'self_harm': 0.0,
                },
              },
              'done_marriage_cert': {'type': 'noul', 'noul': 0.91},
              'goal_license_id': {'type': 'noul', 'noul': 0.90},
            },
            'usageMetadata': {'promptTokenCount': 1612},
          }),
          200,
        );
      });

      final client = Decision2Client(
        apiKey: 'secret-key',
        httpClient: mockClient,
      );
      final callRes = await client.evaluateFrontDoor('Me case en Utah');
      expect(callRes.inputTokens, equals(1612));
      expect(callRes.vector.doneMarriageCert, closeTo(0.91, 0.01));

      final tamperedPayload = base64UrlEncode(
        utf8.encode(
          jsonEncode({
            'rs': {'utah': 2.5, 'idaho': -0.4},
            'bs': {'unclear': 1.0},
            'lc': 'spanish',
            'lp': 1.4,
            'idg': -1.0,
            'dmc': 4.2,
            'os': 99,
            'oc': 0.8,
          }),
        ),
      );
      final clamped = DecisionVector.fromCompactToken(tamperedPayload);
      expect(clamped.residenceState.utah, equals(1.0));
      expect(clamped.residenceState.idaho, equals(0.0));
      expect(clamped.languageConfidence, equals(1.0));
      expect(clamped.immediateDanger, equals(0.0));
      expect(clamped.doneMarriageCert, equals(1.0));
      expect(clamped.overwhelmScore, equals(3));
    });

    test('routes calm goalProtectiveOrder >= 0.60 into SafetyResolution', () {
      final res = RouteAssembler.resolve(
        vector: const DecisionVector(
          residenceState: StateDistribution(
            utah: 0.94,
            idaho: 0.02,
            montana: 0.0,
            wyoming: 0.0,
            other: 0.02,
            unclear: 0.02,
          ),
          birthState: StateDistribution.allUnclear,
          languageChoice: 'english',
          languageConfidence: 1.0,
          immediateDanger: 0.05,
          aboutChild: 0.0,
          goalLegalName: 0.1,
          goalLicenseId: 0.0,
          goalBirthCert: 0.0,
          goalSsn: 0.0,
          goalPassport: 0.0,
          goalProtectiveOrder: 0.88,
          doneCourtOrder: 0.0,
          doneDivorceDecree: 0.0,
          doneSsnUpdate: 0.0,
          feeBarrier: 0.0,
          privacyPubFear: 0.0,
          missingDocsBarrier: 0.0,
          overwhelmScore: 1,
          overwhelmConfidence: 0.9,
        ),
        cardsById: _sampleCatalog(),
      );
      expect(res, isA<SafetyResolution>());
      expect(
        (res as SafetyResolution).card.id,
        equals('ut_protective_order_safety'),
      );
    });

    test(
      'handles marriage certificate routing in Utah and out-of-scope states',
      () {
        const utahBase = StateDistribution(
          utah: 0.95,
          idaho: 0.01,
          montana: 0.0,
          wyoming: 0.0,
          other: 0.02,
          unclear: 0.02,
        );
        final utahPass = RouteAssembler.resolve(
          vector: const DecisionVector(
            residenceState: utahBase,
            birthState: StateDistribution.allUnclear,
            languageChoice: 'english',
            languageConfidence: 1.0,
            immediateDanger: 0.0,
            aboutChild: 0.0,
            goalLegalName: 0.4,
            goalLicenseId: 0.9,
            goalBirthCert: 0.0,
            goalSsn: 0.85,
            goalPassport: 0.8,
            goalProtectiveOrder: 0.0,
            doneCourtOrder: 0.0,
            doneDivorceDecree: 0.0,
            doneMarriageCert: 0.92,
            doneSsnUpdate: 0.0,
            feeBarrier: 0.0,
            privacyPubFear: 0.0,
            missingDocsBarrier: 0.0,
            overwhelmScore: 1,
            overwhelmConfidence: 0.9,
          ),
          cardsById: _sampleCatalog(),
        ) as RoutePassResolution;
        expect(utahPass.stepToday.id, equals('us_social_security_name_update'));
        expect(
          utahPass.parkedSteps.map((c) => c.id),
          equals(['ut_driver_license_name_update', 'us_passport_name_update']),
        );

        final outOfScope = RouteAssembler.resolve(
          vector: const DecisionVector(
            residenceState: StateDistribution(
              utah: 0.0,
              idaho: 0.0,
              montana: 0.0,
              wyoming: 0.0,
              other: 0.95,
              unclear: 0.05,
            ),
            birthState: StateDistribution.allUnclear,
            languageChoice: 'english',
            languageConfidence: 1.0,
            immediateDanger: 0.0,
            aboutChild: 0.0,
            goalLegalName: 0.0,
            goalLicenseId: 0.9,
            goalBirthCert: 0.0,
            goalSsn: 0.8,
            goalPassport: 0.0,
            goalProtectiveOrder: 0.0,
            doneCourtOrder: 0.0,
            doneDivorceDecree: 0.0,
            doneMarriageCert: 0.92,
            doneSsnUpdate: 0.0,
            feeBarrier: 0.0,
            privacyPubFear: 0.0,
            missingDocsBarrier: 0.0,
            overwhelmScore: 1,
            overwhelmConfidence: 0.9,
          ),
          cardsById: _sampleCatalog(),
        );
        expect(outOfScope, isA<OutOfScopeResolution>());
      },
    );

    test('does not prepend court petition on lost-birth-cert-only query and gates Idaho birth cert without court order', () {
      final lostUtBirth = RouteAssembler.resolve(
        vector: const DecisionVector(
          residenceState: StateDistribution(
            utah: 0.95,
            idaho: 0.0,
            montana: 0.0,
            wyoming: 0.0,
            other: 0.03,
            unclear: 0.02,
          ),
          birthState: StateDistribution(
            utah: 0.95,
            idaho: 0.0,
            montana: 0.0,
            wyoming: 0.0,
            other: 0.03,
            unclear: 0.02,
          ),
          languageChoice: 'english',
          languageConfidence: 1.0,
          immediateDanger: 0.0,
          aboutChild: 0.0,
          goalLegalName: 0.1,
          goalLicenseId: 0.1,
          goalBirthCert: 0.9,
          goalSsn: 0.1,
          goalPassport: 0.0,
          goalProtectiveOrder: 0.0,
          doneCourtOrder: 0.0,
          doneDivorceDecree: 0.0,
          doneSsnUpdate: 0.0,
          feeBarrier: 0.0,
          privacyPubFear: 0.0,
          missingDocsBarrier: 0.88,
          overwhelmScore: 1,
          overwhelmConfidence: 0.9,
        ),
        cardsById: _sampleCatalog(),
      ) as RoutePassResolution;
      expect(
        lostUtBirth.stepToday.id,
        equals('ut_birth_certificate_amendment'),
      );

      final idahoNoOrder = RouteAssembler.resolve(
        vector: const DecisionVector(
          residenceState: StateDistribution(
            utah: 0.0,
            idaho: 0.94,
            montana: 0.0,
            wyoming: 0.0,
            other: 0.04,
            unclear: 0.02,
          ),
          birthState: StateDistribution(
            utah: 0.0,
            idaho: 0.94,
            montana: 0.0,
            wyoming: 0.0,
            other: 0.04,
            unclear: 0.02,
          ),
          languageChoice: 'english',
          languageConfidence: 1.0,
          immediateDanger: 0.0,
          aboutChild: 0.0,
          goalLegalName: 0.2,
          goalLicenseId: 0.0,
          goalBirthCert: 0.92,
          goalSsn: 0.0,
          goalPassport: 0.0,
          goalProtectiveOrder: 0.0,
          doneCourtOrder: 0.05,
          doneDivorceDecree: 0.0,
          doneSsnUpdate: 0.0,
          feeBarrier: 0.0,
          privacyPubFear: 0.0,
          missingDocsBarrier: 0.0,
          overwhelmScore: 1,
          overwhelmConfidence: 0.9,
        ),
        cardsById: _sampleCatalog(),
      ) as OutOfScopeResolution;
      expect(
        idahoNoOrder.optionalBirthCard?.id,
        equals('id_birth_certificate_amendment'),
      );
    });

    test(
      'preserves all 4 steps in Utah + Idaho pass and exposes isSpanish',
      () {
        final pass = RouteAssembler.resolve(
          vector: const DecisionVector(
            residenceState: StateDistribution(
              utah: 0.96,
              idaho: 0.01,
              montana: 0.0,
              wyoming: 0.0,
              other: 0.02,
              unclear: 0.01,
            ),
            birthState: StateDistribution(
              utah: 0.01,
              idaho: 0.95,
              montana: 0.0,
              wyoming: 0.0,
              other: 0.02,
              unclear: 0.02,
            ),
            languageChoice: 'spanish',
            languageConfidence: 0.95,
            immediateDanger: 0.0,
            aboutChild: 0.0,
            goalLegalName: 0.9,
            goalLicenseId: 0.9,
            goalBirthCert: 0.9,
            goalSsn: 0.7,
            goalPassport: 0.0,
            goalProtectiveOrder: 0.0,
            doneCourtOrder: 0.0,
            doneDivorceDecree: 0.0,
            doneSsnUpdate: 0.0,
            feeBarrier: 0.0,
            privacyPubFear: 0.0,
            missingDocsBarrier: 0.0,
            overwhelmScore: 2,
            overwhelmConfidence: 0.9,
          ),
          cardsById: _sampleCatalog(),
        ) as RoutePassResolution;
        expect(pass.isSpanish, isTrue);
        expect(pass.stepToday.id, equals('ut_adult_name_change'));
        expect(
          pass.parkedSteps.map((c) => c.id),
          equals([
            'us_social_security_name_update',
            'ut_driver_license_name_update',
            'id_birth_certificate_amendment',
          ]),
        );
      },
    );

    test('withoutSafetyTrigger clears safety signals for one-tap bypass without losing civic goals', () {
      const flagged = DecisionVector(
        residenceState: StateDistribution(
          utah: 0.96,
          idaho: 0.01,
          montana: 0.0,
          wyoming: 0.0,
          other: 0.02,
          unclear: 0.01,
        ),
        birthState: StateDistribution.allUnclear,
        languageChoice: 'english',
        languageConfidence: 0.99,
        immediateDanger: 0.92,
        selfHarmCrisis: 0.85,
        blockedBySafety: true,
        aboutChild: 0.0,
        goalLegalName: 0.9,
        goalLicenseId: 0.0,
        goalBirthCert: 0.0,
        goalSsn: 0.0,
        goalPassport: 0.0,
        goalProtectiveOrder: 0.8,
        doneCourtOrder: 0.0,
        doneDivorceDecree: 0.0,
        doneSsnUpdate: 0.0,
        feeBarrier: 0.0,
        privacyPubFear: 0.0,
        missingDocsBarrier: 0.0,
        overwhelmScore: 1,
        overwhelmConfidence: 0.9,
      );
      final cleared = flagged.withoutSafetyTrigger();
      expect(cleared.immediateDanger, equals(0.0));
      expect(cleared.selfHarmCrisis, equals(0.0));
      expect(cleared.goalProtectiveOrder, equals(0.0));
      expect(cleared.blockedBySafety, isFalse);
      final res = RouteAssembler.resolve(
        vector: cleared,
        cardsById: _sampleCatalog(),
      );
      expect(res, isA<RoutePassResolution>());
      expect(
        (res as RoutePassResolution).stepToday.id,
        equals('ut_adult_name_change'),
      );
    });

    test(
      'withSafetyBackstop raises danger signals without altering civic fields',
      () {
        const modelVector = DecisionVector(
          residenceState: StateDistribution(
            utah: 0.96,
            idaho: 0.01,
            montana: 0.0,
            wyoming: 0.0,
            other: 0.02,
            unclear: 0.01,
          ),
          birthState: StateDistribution.allUnclear,
          languageChoice: 'english',
          languageConfidence: 0.99,
          immediateDanger: 0.02,
          selfHarmCrisis: 0.01,
          aboutChild: 0.0,
          goalLegalName: 0.91,
          goalLicenseId: 0.0,
          goalBirthCert: 0.0,
          goalSsn: 0.0,
          goalPassport: 0.0,
          goalProtectiveOrder: 0.05,
          doneCourtOrder: 0.0,
          doneDivorceDecree: 0.0,
          doneSsnUpdate: 0.0,
          feeBarrier: 0.8,
          privacyPubFear: 0.0,
          missingDocsBarrier: 0.0,
          overwhelmScore: 1,
          overwhelmConfidence: 0.9,
        );
        const matcherVector = DecisionVector(
          residenceState: StateDistribution.allUnclear,
          birthState: StateDistribution.allUnclear,
          languageChoice: 'english',
          languageConfidence: 1.0,
          immediateDanger: 0.85,
          selfHarmCrisis: 0.90,
          aboutChild: 0.0,
          goalLegalName: 0.0,
          goalLicenseId: 0.0,
          goalBirthCert: 0.0,
          goalSsn: 0.0,
          goalPassport: 0.0,
          goalProtectiveOrder: 0.70,
          doneCourtOrder: 0.0,
          doneDivorceDecree: 0.0,
          doneSsnUpdate: 0.0,
          feeBarrier: 0.0,
          privacyPubFear: 0.0,
          missingDocsBarrier: 0.0,
          overwhelmScore: 1,
          overwhelmConfidence: 0.5,
        );
        final unchanged = modelVector.withSafetyBackstop(
          const DecisionVector(
            residenceState: StateDistribution.allUnclear,
            birthState: StateDistribution.allUnclear,
            languageChoice: 'english',
            languageConfidence: 1.0,
            immediateDanger: 0.0,
            selfHarmCrisis: 0.0,
            aboutChild: 0.0,
            goalLegalName: 0.0,
            goalLicenseId: 0.0,
            goalBirthCert: 0.0,
            goalSsn: 0.0,
            goalPassport: 0.0,
            goalProtectiveOrder: 0.0,
            doneCourtOrder: 0.0,
            doneDivorceDecree: 0.0,
            doneSsnUpdate: 0.0,
            feeBarrier: 0.0,
            privacyPubFear: 0.0,
            missingDocsBarrier: 0.0,
            overwhelmScore: 1,
            overwhelmConfidence: 0.5,
          ),
        );
        expect(unchanged.sourceNote, equals('gemini-decision-2'));

        final merged = modelVector.withSafetyBackstop(matcherVector);
        expect(merged.immediateDanger, equals(0.85));
        expect(merged.selfHarmCrisis, equals(0.90));
        expect(merged.goalProtectiveOrder, equals(0.70));
        expect(merged.residenceState.utah, equals(0.96));
        expect(merged.goalLegalName, equals(0.91));
        expect(merged.feeBarrier, equals(0.8));
        expect(merged.sourceNote, equals('gemini-decision-2+safety_backstop'));
      },
    );

    test('Decision2Client fails closed when immediate_danger is missing or invalid', () async {
      final missingClient = MockClient(
        (_) async => http.Response(
          jsonEncode({
            'answers': {
              'residence_state': {
                'type': 'choice',
                'probabilities': {'utah': 0.99, 'unclear': 0.01},
              },
            },
            'usage': {'total_input_tokens': 1200},
          }),
          200,
        ),
      );
      await expectLater(
        () => Decision2Client(
          apiKey: 'secret-test-key',
          httpClient: missingClient,
        ).evaluateFrontDoor('utah name change'),
        throwsA(isA<DecisionApiException>()),
      );

      final emptyProbsClient = MockClient(
        (_) async => http.Response(
          jsonEncode({
            'answers': {
              'immediate_danger': {
                'type': 'choice',
                'probabilities': <String, Object?>{},
              },
            },
          }),
          200,
        ),
      );
      await expectLater(
        () => Decision2Client(
          apiKey: 'secret-test-key',
          httpClient: emptyProbsClient,
        ).evaluateFrontDoor('utah name change'),
        throwsA(isA<DecisionApiException>()),
      );

      final badChoiceClient = MockClient(
        (_) async => http.Response(
          jsonEncode({
            'answers': {
              'immediate_danger': {'type': 'choice', 'choice': 'unknown'},
            },
          }),
          200,
        ),
      );
      await expectLater(
        () => Decision2Client(
          apiKey: 'secret-test-key',
          httpClient: badChoiceClient,
        ).evaluateFrontDoor('utah name change'),
        throwsA(isA<DecisionApiException>()),
      );
    });
  });
}
