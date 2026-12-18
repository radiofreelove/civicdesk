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
      expect(driftFlags.first.isWarning, isFalse);
    },
  );

  test('checks officialUrl, web contact channels, and sources with User-Agent; distinguishes 403 warnings from 404 hard flags', () async {
    final seenAgents = <String>[];
    final mockWeb = MockClient((request) async {
      seenAgents.add(request.headers['user-agent'] ?? '');
      return switch (request.url.toString()) {
        'https://www.utcourts.gov/' => http.Response('ok', 200),
        'https://www.utcourts.gov/waf' => http.Response('blocked', 403),
        'https://www.utcourts.gov/missing' => http.Response('gone', 404),
        _ => http.Response('ok', 200),
      };
    });

    const card = RouteCard(
      id: 'ut_test_links',
      slug: 'test-links',
      state: CivicState.ut,
      service: CivicServiceId.courtNameChange,
      status: CardStatus.verified,
      lastChecked: '2026-12-18',
      title: 'Test Utah links',
      summary: 'Summary.',
      office: 'Utah District Court',
      feeSummary: r'$0',
      typicalTimeline: '1 week',
      ctaLabel: 'Open Utah Courts link test',
      officialUrl: 'https://www.utcourts.gov/',
      officialDomain: 'www.utcourts.gov',
      whatHappensNext: 'Responds in 1 week.',
      feeWaiverGuidance: 'Free.',
      privacyAndSafetyGuidance: 'Private.',
      beforeYouStartItems: ['Item one', 'Item two'],
      contactChannels: [
        CardContactChannel(
          type: ContactChannelType.web,
          label: 'Online portal',
          value: 'https://www.utcourts.gov/waf',
        ),
      ],
      sources: [
        CardSource(
          label: 'Missing source',
          url: 'https://www.utcourts.gov/missing',
          kind: 'official_html',
        ),
      ],
    );

    var decisionCalls = 0;
    final mockDecision = MockClient((_) async {
      decisionCalls++;
      return http.Response('{}', 200);
    });

    final runner = WatchRunner(
      httpClient: mockWeb,
      decisionClient: Decision2Client(
        apiKey: 'mock-key',
        httpClient: mockDecision,
      ),
    );

    final linkFlags = await runner.checkCard(
      card: card,
      dryRun: false,
      linksOnly: true,
    );
    expect(decisionCalls, equals(0));
    expect(seenAgents.length, equals(3));
    expect(seenAgents, everyElement(equals(WatchRunner.userAgent)));
    expect(linkFlags.length, equals(2));
    expect(
      linkFlags.where((f) => f.isWarning).map((f) => f.sourceUrl),
      equals(['https://www.utcourts.gov/waf']),
    );
    expect(
      linkFlags.where((f) => !f.isWarning).map((f) => f.sourceUrl),
      equals(['https://www.utcourts.gov/missing']),
    );
  });

  test('concatenates multiple sources into one Decision 2 call per card and tracks spend', () async {
    const card = RouteCard(
      id: 'ut_multi_source',
      slug: 'multi-source',
      state: CivicState.ut,
      service: CivicServiceId.courtNameChange,
      status: CardStatus.verified,
      lastChecked: '2026-12-18',
      title: 'Test multi source',
      summary: 'Summary.',
      office: 'Utah District Court',
      feeSummary: r'$375',
      typicalTimeline: '4 weeks',
      ctaLabel: 'Open Utah Courts guide',
      officialUrl: 'https://www.utcourts.gov/guide',
      officialDomain: 'www.utcourts.gov',
      whatHappensNext: 'Hearing in 4 weeks.',
      feeWaiverGuidance: 'Fee waiver available.',
      privacyAndSafetyGuidance: 'Private.',
      beforeYouStartItems: ['Item one', 'Item two'],
      contactChannels: [],
      assertions: [
        CardAssertion(
          id: 'fee_375',
          question: r'Is the filing fee still $375?',
          expectedAnswer: true,
        ),
      ],
      sources: [
        CardSource(
          label: 'Eligibility page',
          url: 'https://www.utcourts.gov/guide',
          kind: 'official_html',
        ),
        CardSource(
          label: 'Fees page',
          url: 'https://www.utcourts.gov/fees',
          kind: 'official_html',
        ),
      ],
    );

    final capturedInputs = <String>[];
    final mockDecision = MockClient((request) async {
      final decoded = jsonDecode(request.body) as Map<String, Object?>;
      capturedInputs.add(decoded['input'] as String);
      return http.Response(
        jsonEncode({
          'usage': {'totalInputTokens': 1500},
          'answers': {
            'material_change': {'type': 'score', 'score': 1.0},
            'assert_fee_375': {'type': 'noul', 'noul': 0.99},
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

    final flags = await runner.checkCard(
      card: card,
      dryRun: false,
      sourceContentsByUrl: const {
        'https://www.utcourts.gov/guide': 'Must live in county for 1 year.',
        'https://www.utcourts.gov/fees': r'Petition filing fee is $375.',
      },
    );
    expect(flags, isEmpty);
    expect(capturedInputs.length, equals(1));
    expect(
      capturedInputs.first,
      contains('[SOURCE: https://www.utcourts.gov/guide]'),
    );
    expect(
      capturedInputs.first,
      contains('[SOURCE: https://www.utcourts.gov/fees]'),
    );
    expect(runner.lastCallSpentMicros, greaterThan(0));

    // Respects monthly SpendGuard ceiling when accumulated spend is already near the limit.
    final blockedFlags = await runner.checkCard(
      card: card,
      dryRun: false,
      monthSpentMicros: SpendConfig.defaults.monthlyHardStopMicros,
      sourceContentsByUrl: const {
        'https://www.utcourts.gov/guide': 'Changed text.',
        'https://www.utcourts.gov/fees': 'Changed fees.',
      },
    );
    expect(blockedFlags.length, equals(1));
    expect(blockedFlags.first.reason, contains('Skipped Decision 2'));
    expect(capturedInputs.length, equals(1));
  });

  test('extracts HTTPS URLs cleanly without trailing punctuation', () {
    const sample =
        'Links: "https://www.usa.gov/state-governments", '
        '(https://www.weather.gov/), and https://github.com/radiofreelove/civicdesk. '
        'Ignore incomplete https:// prefix.';
    expect(
      WatchRunner.extractHttpsUrls(sample),
      equals([
        'https://www.usa.gov/state-governments',
        'https://www.weather.gov/',
        'https://github.com/radiofreelove/civicdesk',
      ]),
    );
  });
}
