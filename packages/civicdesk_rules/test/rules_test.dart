import 'package:civicdesk_model/civicdesk_model.dart';
import 'package:civicdesk_rules/civicdesk_rules.dart';
import 'package:test/test.dart';

RouteCard _validCard({
  String? title,
  String? summary,
  String? feeWaiverGuidance,
  String? privacyAndSafetyGuidance,
  String? ctaLabel,
  String? whatHappensNext,
  List<String>? beforeYouStartItems,
  List<CardContactChannel>? contactChannels,
  List<String>? allowedOfficialTerms,
}) {
  return RouteCard(
    id: 'ut_test_card',
    slug: 'adult-name-change',
    state: CivicState.ut,
    service: CivicServiceId.courtNameChange,
    status: CardStatus.verified,
    lastChecked: '2026-12-17',
    title: title ?? 'Ask the Utah district court for a name change order',
    summary:
        summary ??
        'You can file your name change form in the county where you live.',
    office: 'Utah District Court',
    feeSummary: r'$375 filing fee ($0 with approved fee waiver)',
    typicalTimeline: '4 to 8 weeks',
    ctaLabel: ctaLabel ?? 'Open Utah Courts name change guide',
    officialUrl: 'https://www.utcourts.gov/en/self-help/case-categories/family/name-change.html',
    officialDomain: 'www.utcourts.gov',
    whatHappensNext: whatHappensNext ?? 'The court clerk sets a short hearing after reviewing your forms, usually within 4 to 6 weeks.',
    feeWaiverGuidance: feeWaiverGuidance ?? 'Ask for the free fee waiver form when you file if you cannot pay the fee.',
    privacyAndSafetyGuidance:
        privacyAndSafetyGuidance ??
        'Utah does not require newspaper notice for adult name changes.',
    beforeYouStartItems:
        beforeYouStartItems ??
        const [
          'Photo ID, even if it still shows your old name',
          'Offender registry certification form from the court packet',
        ],
    contactChannels:
        contactChannels ??
        const [
          CardContactChannel(
            type: ContactChannelType.onlineFiling,
            label: 'Online court form tool',
            value: 'https://www.utcourts.gov/ocap/',
          ),
        ],
    allowedOfficialTerms: allowedOfficialTerms ?? const [],
  );
}

void main() {
  group('UK Home Office and plain-language rules', () {
    test('valid plain-language card passes all 9 rules', () {
      expect(CopyRules.checkRouteCard(_validCard()), isEmpty);
    });

    test('Rule 1: house style rejects em-dash, curly quotes, exclamation, arrows', () {
      final findings = CopyRules.checkRouteCard(
        _validCard(
          summary:
              'Step one \u2014 wait 4 weeks! Open link \u2197 \u201CHelp\u201D',
        ),
      );
      final ids = findings.map((f) => f.ruleId).toSet();
      expect(ids, contains('house_style'));
      expect(
        findings.where((f) => f.ruleId == 'house_style').length,
        equals(4),
      );
    });

    test(
      'Rule 2: plain language rejects unquoted legalese and statutory codes',
      () {
        final bad = CopyRules.checkRouteCard(
          _validCard(
            feeWaiverGuidance: 'Petitioner may request in forma pauperis relief under U.C.A. 78B-1-101.',
          ),
        );
        expect(
          bad.where((f) => f.ruleId == 'plain_language').length,
          equals(3),
        );
      },
    );

    test('Rule 2: plain language allows quoted, allowlisted, explained official terms', () {
      final ok = CopyRules.checkRouteCard(
        _validCard(
          privacyAndSafetyGuidance: 'Ask the clerk for an "ex parte" order, which means an emergency temporary order before a full hearing.',
          allowedOfficialTerms: const ['ex parte'],
        ),
      );
      expect(ok, isEmpty);
    });

    test('Rule 3: rejects idioms and figures of speech', () {
      final bad = CopyRules.checkRouteCard(
        _validCard(summary: 'Skip the red tape and do not jump through hoops.'),
      );
      expect(bad.where((f) => f.ruleId == 'no_idioms').length, equals(2));
    });

    test(
      'Rule 4: enforces sentence length, paragraph length, and checklist count',
      () {
        final bad = CopyRules.checkRouteCard(
          _validCard(
            summary: 'One two three four five six seven eight nine ten eleven twelve thirteen fourteen fifteen sixteen seventeen eighteen nineteen twenty twenty-one twenty-two twenty-three twenty-four twenty-five.',
            beforeYouStartItems: const ['Only one item'],
          ),
        );
        expect(
          bad.where((f) => f.ruleId == 'sentence_and_density').length,
          equals(2),
        );
      },
    );

    test('Rule 5: rejects vague CTA labels and requires action verb', () {
      final vague = CopyRules.checkRouteCard(
        _validCard(ctaLabel: 'Click here'),
      );
      expect(vague.any((f) => f.ruleId == 'descriptive_actions'), isTrue);

      final noVerb = CopyRules.checkRouteCard(
        _validCard(ctaLabel: 'Utah Courts name change page'),
      );
      expect(noVerb.any((f) => f.ruleId == 'descriptive_actions'), isTrue);
    });

    test(
      'Rule 6: rejects 4+ uppercase words and italic/underline HTML tags',
      () {
        final badCard = CopyRules.checkRouteCard(
          _validCard(summary: 'Bring your REAL identification card to UTAH.'),
        );
        expect(
          badCard.where((f) => f.ruleId == 'dyslexia_formatting').length,
          equals(2),
        );

        final badHtml = CopyRules.checkDyslexiaHtml(
          'test.html',
          '<p style="text-align: justify"><em>Read</em> <u>carefully</u></p>',
        );
        expect(badHtml.length, equals(2));
      },
    );

    test('Rule 7: requires expectation timing and matching https domain', () {
      final bad = CopyRules.checkRouteCard(
        _validCard(whatHappensNext: 'The clerk files your form.'),
      );
      expect(bad.any((f) => f.ruleId == 'anxiety_expectations'), isTrue);
    });

    test('Rule 8: voice-only contact channels fail without SMS/TTY/chat/web/email/online', () {
      final bad = CopyRules.checkRouteCard(
        _validCard(
          contactChannels: const [
            CardContactChannel(
              type: ContactChannelType.voice,
              label: 'Court phone line',
              value: '801-555-0100',
            ),
          ],
        ),
      );
      expect(bad.any((f) => f.ruleId == 'deaf_non_phone_channel'), isTrue);

      final okWithWeb = CopyRules.checkRouteCard(
        _validCard(
          contactChannels: const [
            CardContactChannel(
              type: ContactChannelType.voice,
              label: 'Court phone line',
              value: '801-555-0100',
            ),
            CardContactChannel(
              type: ContactChannelType.web,
              label: 'Court contact page',
              value:
                  'https://www.utcourts.gov/en/self-help/services/contact.html',
            ),
          ],
        ),
      );
      expect(okWithWeb, isEmpty);
    });

    test('Rule 9: rejects directive or predictive legal advice', () {
      final bad = CopyRules.checkRouteCard(
        _validCard(
          summary: 'We advise that you should file right now because the judge will approve it.',
        ),
      );
      expect(bad.where((f) => f.ruleId == 'no_legal_advice').length, equals(3));
    });

    test('Rule 7: validates https:// syntax on URL-typed contactChannels and sources', () {
      final bad = CopyRules.checkRouteCard(
        const RouteCard(
          id: 'ut_bad_urls',
          slug: 'bad-urls',
          state: CivicState.ut,
          service: CivicServiceId.courtNameChange,
          status: CardStatus.verified,
          lastChecked: '2026-12-18',
          title: 'Ask the Utah district court for a name change order',
          summary: 'You can file your name change form in the county where you live.',
          office: 'Utah District Court',
          feeSummary: r'$375',
          typicalTimeline: '4 weeks',
          ctaLabel: 'Open Utah Courts name change guide',
          officialUrl: 'https://www.utcourts.gov/',
          officialDomain: 'www.utcourts.gov',
          whatHappensNext: 'Hearing happens within 4 weeks.',
          feeWaiverGuidance: 'Fee waiver available.',
          privacyAndSafetyGuidance: 'Privacy note.',
          beforeYouStartItems: ['Photo ID', 'Signed form'],
          contactChannels: [
            CardContactChannel(
              type: ContactChannelType.web,
              label: 'Insecure court page',
              value: 'http://www.utcourts.gov/',
            ),
          ],
          sources: [
            CardSource(
              label: 'Broken source',
              url: 'not-a-url',
              kind: 'official_html',
            ),
          ],
        ),
      );
      expect(
        bad.where((f) => f.field == 'contact_channels[0].value'),
        isNotEmpty,
      );
      expect(bad.where((f) => f.field == 'sources[0].url'), isNotEmpty);
    });
  });
}
