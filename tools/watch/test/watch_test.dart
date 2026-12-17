import 'dart:convert';

import 'package:civicdesk_decide/civicdesk_decide.dart';
import 'package:civicdesk_model/civicdesk_model.dart';
import 'package:civicdesk_watch/civicdesk_watch.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

void main() {
  test(
    'WatchRunner skips unchanged SHA-256 pages and flags broken assertions',
    () async {
      const unchangedText =
          r'Utah adult name change fee is $375 with fee waiver.';
      final unchangedSha = WatchRunner.fingerprintText(unchangedText);

      final card = RouteCard(
        id: 'ut_adult_name_change',
        slug: 'adult-name-change',
        state: CivicState.ut,
        service: CivicServiceId.courtNameChange,
        status: CardStatus.verified,
        lastChecked: '2026-12-17',
        title: 'Ask the Utah district court for a name change order',
        summary: 'File your forms in Utah.',
        office: 'Utah District Court',
        feeSummary: r'$375',
        typicalTimeline: '4 to 8 weeks',
        ctaLabel: 'Open Utah Courts guide',
        officialUrl: 'https://www.utcourts.gov/',
        officialDomain: 'www.utcourts.gov',
        whatHappensNext: 'Hearing in 4 weeks.',
        feeWaiverGuidance: 'Free fee waiver.',
        privacyAndSafetyGuidance: 'No newspaper notice.',
        beforeYouStartItems: const ['Photo ID', 'Background check'],
        contactChannels: const [],
        assertions: const [
          CardAssertion(
            id: 'fee_375',
            question: r'Is the filing fee still $375?',
            expectedAnswer: true,
          ),
        ],
        sources: [
          CardSource(
            label: 'Utah Courts',
            url: 'https://www.utcourts.gov/test',
            kind: 'official_html',
            lastCheckedSha256: unchangedSha,
          ),
        ],
      );

      final mockDecision = MockClient((_) async {
        return http.Response(
          jsonEncode({
            'answers': {
              'material_change': {'type': 'score', 'score': 3.2},
              'assert_fee_375': {'type': 'noul', 'noul': 0.08},
            },
          }),
          200,
        );
      });

      final runner = WatchRunner(
        decisionClient: Decision2Client(
          apiKey: 'mock-key',
          httpClient: mockDecision,
        ),
      );

      // Unchanged source produces 0 flags and 0 AI calls.
      final cleanFlags = await runner.checkCard(
        card: card,
        dryRun: false,
        sourceContentsByUrl: const {
          'https://www.utcourts.gov/test': unchangedText,
        },
      );
      expect(cleanFlags, isEmpty);

      // Changed fee text triggers Decision 2 check and flags assertion failure.
      final driftFlags = await runner.checkCard(
        card: card,
        dryRun: false,
        sourceContentsByUrl: const {
          'https://www.utcourts.gov/test':
              r'Utah Legislature raised name change filing fee to $450.',
        },
      );
      expect(driftFlags.length, equals(1));
      expect(driftFlags.first.reason, contains('fee_375'));
    },
  );
}
