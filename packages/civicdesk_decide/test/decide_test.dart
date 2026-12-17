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

    test('caps output at 400 characters', () {
      final longInput = 'Salt Lake ' * 80;
      expect(PiiScrubber.scrub(longInput).length, lessThanOrEqualTo(400));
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
  });
}
