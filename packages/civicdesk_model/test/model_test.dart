import 'package:civicdesk_model/civicdesk_model.dart';
import 'package:test/test.dart';

void main() {
  group('CivicPalette contrast invariants', () {
    for (final palette in [CivicPalette.daylight, CivicPalette.night]) {
      test('${palette.name} meets WCAG 2.2 AA and AAA targets', () {
        for (final pair in palette.contrastPairs()) {
          final ratio = contrastRatio(pair.fg, pair.bg);
          expect(
            ratio,
            greaterThanOrEqualTo(pair.minRatio),
            reason:
                '${pair.label} ratio ${ratio.toStringAsFixed(2)}:1 is below '
                '${pair.minRatio}:1 (${formatHexRgb(pair.fg)} on ${formatHexRgb(pair.bg)})',
          );
        }
      });
    }
  });

  group('RouteCard serialization', () {
    test('round-trips JSON and produces stable SHA-256 digest', () {
      const card = RouteCard(
        id: 'ut_court_name',
        slug: 'adult-name-change',
        state: CivicState.ut,
        service: CivicServiceId.courtNameChange,
        status: CardStatus.verified,
        lastChecked: '2026-12-17',
        title: 'Ask the Utah district court for a name change order',
        summary: 'File a name change form in the county where you live.',
        office: 'Utah District Court',
        feeSummary: r'$375 filing fee ($0 with approved fee waiver)',
        typicalTimeline: '4 to 8 weeks',
        ctaLabel: 'Open Utah Courts name change guide',
        officialUrl: 'https://www.utcourts.gov/en/self-help/case-categories/family/name-change.html',
        officialDomain: 'www.utcourts.gov',
        whatHappensNext: 'The court clerk schedules a short hearing after your background check arrives.',
        feeWaiverGuidance:
            'Use the free fee waiver form if you cannot pay the court fee.',
        privacyAndSafetyGuidance:
            'Utah does not require newspaper notice for adult name changes.',
        beforeYouStartItems: [
          'Photo ID, even if it has your old name',
          'Offender registry certification form from the court packet',
        ],
        contactChannels: [
          CardContactChannel(
            type: ContactChannelType.onlineFiling,
            label: 'Online court form tool',
            value: 'https://www.utcourts.gov/ocap/',
          ),
          CardContactChannel(
            type: ContactChannelType.web,
            label: 'Self-Help Center contact page',
            value:
                'https://www.utcourts.gov/en/self-help/services/contact.html',
          ),
          CardContactChannel(
            type: ContactChannelType.email,
            label: 'Self-Help Center email',
            value: 'selfhelp@utcourts.gov',
          ),
        ],
        allowedOfficialTerms: [],
      );

      final parsed = RouteCard.fromJson(card.toJson());
      expect(parsed.id, equals('ut_court_name'));
      expect(parsed.routePath, equals('/ut/adult-name-change/'));
      expect(parsed.contactChannels.length, equals(3));
      expect(parsed.contentDigest(), equals(card.contentDigest()));
      expect(parsed.contentDigest().length, equals(64));

      expect(CivicState.tryParse('other'), equals(CivicState.other));
      expect(
        CivicServiceId.tryParse('crisis_support'),
        equals(CivicServiceId.crisisSupport),
      );
      expect(ContactChannelType.parse('web'), equals(ContactChannelType.web));
      expect(
        ContactChannelType.parse('email'),
        equals(ContactChannelType.email),
      );
      expect(
        PrerequisiteId.parse('marriage_certificate'),
        equals(PrerequisiteId.marriageCertificate),
      );
    });

    test(
      'round-trips smsBody, missingDocumentsGuidance, and hasFeeWaiver cleanly',
      () {
        const hotlineCard = RouteCard(
          id: 'us_national_safety_support',
          slug: 'safety-support',
          state: CivicState.us,
          service: CivicServiceId.protectiveOrderSafety,
          status: CardStatus.verified,
          lastChecked: '2026-12-18',
          title: 'Get safe support and local emergency help right now',
          summary: 'Free advocates are available 24/7.',
          office: 'National Domestic Violence Hotline',
          feeSummary: r'$0 for hotline support',
          typicalTimeline: 'Within minutes',
          ctaLabel: 'Open National Domestic Violence Hotline',
          officialUrl: 'https://www.thehotline.org/',
          officialDomain: 'www.thehotline.org',
          whatHappensNext: 'An advocate answers within minutes.',
          feeWaiverGuidance: 'Hotline support is always free.',
          privacyAndSafetyGuidance: 'Advocates do not share your call.',
          missingDocumentsGuidance:
              'You do not need photo ID or vital records to call.',
          hasFeeWaiver: false,
          beforeYouStartItems: ['You do not need ID', 'Call 911 in danger'],
          contactChannels: [
            CardContactChannel(
              type: ContactChannelType.sms,
              label: 'Hotline text line',
              value: 'Text START to 88788',
              smsBody: 'START',
            ),
          ],
        );

        final parsed = RouteCard.fromJson(hotlineCard.toJson());
        expect(parsed.contactChannels.single.smsBody, equals('START'));
        expect(
          parsed.missingDocumentsGuidance,
          equals('You do not need photo ID or vital records to call.'),
        );
        expect(parsed.hasFeeWaiver, isFalse);
        expect(parsed.showFeeWaiverDrawer, isFalse);
        expect(parsed.contentDigest(), equals(hotlineCard.contentDigest()));

        const inferredCrisis = RouteCard(
          id: 'us_crisis_lifeline_988',
          slug: 'crisis-lifeline-988',
          state: CivicState.us,
          service: CivicServiceId.crisisSupport,
          status: CardStatus.verified,
          lastChecked: '2026-12-18',
          title: 'Reach free 24/7 mental health crisis support',
          summary: 'Counselors listen free.',
          office: '988 Lifeline',
          feeSummary: r'$0',
          typicalTimeline: 'Within minutes',
          ctaLabel: 'Open 988 Lifeline',
          officialUrl: 'https://988lifeline.org/',
          officialDomain: '988lifeline.org',
          whatHappensNext: 'A counselor connects within minutes.',
          feeWaiverGuidance: 'Calling 988 is always free.',
          privacyAndSafetyGuidance: 'Calls are confidential.',
          beforeYouStartItems: ['No ID needed', 'Call or text 988'],
          contactChannels: [],
        );
        expect(inferredCrisis.showFeeWaiverDrawer, isFalse);
      },
    );
  });
}
