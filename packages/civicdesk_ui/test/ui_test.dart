import 'package:civicdesk_decide/civicdesk_decide.dart';
import 'package:civicdesk_model/civicdesk_model.dart';
import 'package:civicdesk_rules/civicdesk_rules.dart';
import 'package:civicdesk_ui/civicdesk_ui.dart';
import 'package:test/test.dart';

RouteCard _sampleCard({
  String id = 'ut_adult_name_change',
  CivicState state = CivicState.ut,
  CivicServiceId service = CivicServiceId.courtNameChange,
  String office = 'Utah District Court',
  String title = 'Ask the Utah district court for a name change order',
  List<CardContactChannel>? contactChannels,
  String? missingDocumentsGuidance,
  bool? hasFeeWaiver,
}) {
  return RouteCard(
    id: id,
    slug: id,
    state: state,
    service: service,
    status: CardStatus.verified,
    lastChecked: '2026-12-18',
    title: title,
    summary: 'File your forms in the Utah county where you live.',
    office: office,
    feeSummary: r'$375 filing fee ($0 with approved fee waiver)',
    typicalTimeline: '4 to 8 weeks',
    ctaLabel: 'Open Utah Courts name change guide',
    officialUrl: 'https://www.utcourts.gov/en/self-help/case-categories/family/name-change.html',
    officialDomain: 'www.utcourts.gov',
    whatHappensNext: 'A hearing happens within 4 to 8 weeks.',
    feeWaiverGuidance: 'Include the free fee waiver form.',
    privacyAndSafetyGuidance: 'Utah does not ask for newspaper notice.',
    missingDocumentsGuidance: missingDocumentsGuidance,
    hasFeeWaiver: hasFeeWaiver,
    beforeYouStartItems: const ['Photo ID', 'Certified petition'],
    contactChannels:
        contactChannels ??
        const [
          CardContactChannel(
            type: ContactChannelType.voice,
            label: 'Phone',
            value: '1-888-683-0009',
          ),
          CardContactChannel(
            type: ContactChannelType.sms,
            label: 'Text message',
            value: '1-801-742-1898',
          ),
          CardContactChannel(
            type: ContactChannelType.email,
            label: 'Email',
            value: 'selfhelp@utcourts.gov',
          ),
          CardContactChannel(
            type: ContactChannelType.web,
            label: 'Online contact',
            value:
                'https://www.utcourts.gov/en/self-help/services/contact.html',
          ),
        ],
    sources: const [
      CardSource(
        label: 'Utah Courts name change guide',
        url: 'https://www.utcourts.gov/en/self-help/case-categories/family/name-change.html',
        kind: 'html',
      ),
    ],
  );
}

void main() {
  test(
    'renders zero-JS Editorial front door and Route Pass with auto night mode',
    () {
      final frontHtml = renderHtmlDocument(
        CivicPages.buildFrontDoorDocument(
          stylesheetHref: '/assets/styles.abc123.css',
          theme: CivicThemeMode.night,
        ),
      );
      expect(frontHtml, contains('<!DOCTYPE html>'));
      expect(frontHtml, isNot(contains('<script')));
      expect(
        frontHtml,
        contains(
          'id="theme-night" type="radio" name="theme" value="night" checked',
        ),
      );
      expect(frontHtml, contains('form="ask-form"'));
      expect(frontHtml, contains('Leave this site fast'));
      expect(frontHtml, contains('href="/privacy/"'));
      expect(
        frontHtml,
        contains(
          '<h1 class="display-title"><label for="question-input">How can we help?</label></h1>',
        ),
      );
      expect(
        frontHtml,
        contains(
          'Include your state and what you need to update, in your own words. Leave out names, birthdays, case numbers, and addresses.',
        ),
      );
      expect(
        frontHtml,
        contains(
          'placeholder="Example: I live in Utah, was born in Idaho, and need to update my license and birth certificate."',
        ),
      );
      expect(
        frontHtml,
        contains(
          '<p class="body-sm form-caption">CivicDesk saves nothing. Scrubbed notes go to Google for routing, which may keep abuse logs for 55 days.</p>',
        ),
      );
      expect(
        frontHtml,
        contains('Not legal advice. Every guide is written by humans.'),
      );
      expect(frontHtml, contains('Guides by state'));
      expect(frontHtml, contains('Safety and 988 help'));
      expect(frontHtml, contains('How it works'));
      expect(frontHtml, contains('>Privacy</a>'));
      expect(frontHtml, isNot(contains('brand-tagline')));
      expect(frontHtml, isNot(contains('privacy-strip')));
      expect(frontHtml, isNot(contains('Describe your situation')));
      expect(frontHtml, isNot(contains('Browse plain directory')));
      expect(frontHtml, isNot(contains('Covers Utah guides')));
      expect(frontHtml, isNot(contains('Independent public-interest rules')));
      expect('href="/directory/"'.allMatches(frontHtml).length, equals(1));
      expect('href="/privacy/"'.allMatches(frontHtml).length, equals(1));
      expect(CopyRules.checkDyslexiaHtml('front.html', frontHtml), isEmpty);

      final passHtml = renderHtmlDocument(
        CivicPages.buildRoutePassDocument(
          stylesheetHref: '/assets/styles.abc123.css',
          resolution: RoutePassResolution(
            vector: const DecisionVector(
              residenceState: StateDistribution(
                utah: 0.98,
                idaho: 0.01,
                montana: 0.0,
                wyoming: 0.0,
                other: 0.01,
                unclear: 0.0,
              ),
              birthState: StateDistribution.allUnclear,
              languageChoice: 'english',
              languageConfidence: 0.99,
              immediateDanger: 0.01,
              aboutChild: 0.01,
              goalLegalName: 0.9,
              goalLicenseId: 0.1,
              goalBirthCert: 0.1,
              goalSsn: 0.1,
              goalPassport: 0.0,
              goalProtectiveOrder: 0.0,
              doneCourtOrder: 0.01,
              doneDivorceDecree: 0.0,
              doneSsnUpdate: 0.0,
              feeBarrier: 0.95,
              privacyPubFear: 0.05,
              missingDocsBarrier: 0.05,
              overwhelmScore: 3,
              overwhelmConfidence: 0.9,
              usedFallback: true,
              fallbackReason: FallbackReason.budgetCap,
            ),
            routingReason: 'Test pass',
            residenceState: CivicState.ut,
            birthState: null,
            stepToday: _sampleCard(),
            parkedSteps: const [],
            showCalmBanner: true,
            openFeeWaiver: true,
            openPrivacySafety: false,
            openBeforeYouStart: false,
            aboutChild: false,
            unclearCourtNote: false,
            unmappedBirthState: true,
          ),
        ),
      );
      expect(passHtml, contains('drawer is-highlighted'));
      expect(passHtml, contains('Monthly AI budget limit was reached'));
      expect(passHtml, contains('Birth state outside Utah and Idaho'));
      expect(passHtml, contains('href="tel:18886830009"'));
      expect(passHtml, contains('href="sms:18017421898"'));
      expect(passHtml, contains('href="mailto:selfhelp@utcourts.gov"'));
      expect(passHtml, isNot(contains('<script')));
      expect(CopyRules.checkDyslexiaHtml('pass.html', passHtml), isEmpty);
    },
  );

  test('renders un-preselected state choice, out-of-scope, safety, privacy, rate-limit, and 404 pages safely', () {
    final stateChoiceHtml = renderHtmlDocument(
      CivicPages.buildStateChoiceDocument(
        stylesheetHref: '/styles.css',
        resolution: const StateChoiceResolution(
          vector: DecisionVector(
            residenceState: StateDistribution.allUnclear,
            birthState: StateDistribution.allUnclear,
            languageChoice: 'english',
            languageConfidence: 1.0,
            immediateDanger: 0.0,
            aboutChild: 0.0,
            goalLegalName: 0.9,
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
            overwhelmConfidence: 1.0,
          ),
          routingReason: 'Missing state',
          topGuess: 'unclear',
        ),
      ),
    );
    expect(stateChoiceHtml, contains('value="other"'));
    expect(stateChoiceHtml, isNot(contains('name="state" value="ut" checked')));
    expect(
      CopyRules.checkDyslexiaHtml('state_choice.html', stateChoiceHtml),
      isEmpty,
    );

    final outOfScopeHtml = renderHtmlDocument(
      CivicPages.buildOutOfScopeDocument(
        stylesheetHref: '/styles.css',
        resolution: OutOfScopeResolution(
          vector: const DecisionVector(
            residenceState: StateDistribution(
              utah: 0.0,
              idaho: 0.0,
              montana: 0.0,
              wyoming: 0.0,
              other: 0.96,
              unclear: 0.04,
            ),
            birthState: StateDistribution.allUnclear,
            languageChoice: 'english',
            languageConfidence: 1.0,
            immediateDanger: 0.0,
            aboutChild: 0.0,
            goalLegalName: 0.9,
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
            overwhelmConfidence: 1.0,
            usedFallback: true,
            fallbackReason: FallbackReason.unavailable,
          ),
          routingReason: 'Out of scope test',
          requestedState: CivicState.other,
          federalCards: [
            _sampleCard(
              id: 'us_passport_name_update',
              state: CivicState.us,
              service: CivicServiceId.passportUpdate,
            ),
          ],
          unclearBirthState: true,
        ),
      ),
    );
    expect(outOfScopeHtml, contains('State rules outside Utah and Idaho'));
    expect(outOfScopeHtml, contains('Decision 2 could not be reached'));
    expect(
      CopyRules.checkDyslexiaHtml('out_of_scope.html', outOfScopeHtml),
      isEmpty,
    );

    final safetyHtml = renderHtmlDocument(
      CivicPages.buildSafetyDocument(
        stylesheetHref: '/styles.css',
        card: _sampleCard(
          id: 'us_crisis_lifeline_988',
          state: CivicState.us,
          service: CivicServiceId.crisisSupport,
        ),
        secondaryCard: _sampleCard(
          id: 'ut_protective_order_safety',
          state: CivicState.ut,
          service: CivicServiceId.protectiveOrderSafety,
        ),
        isSelfHarmCrisis: true,
        resolvedState: CivicState.ut,
        isStaticHub: true,
      ),
    );
    expect(safetyHtml, contains('href="tel:911"'));
    expect(safetyHtml, contains('href="tel:988"'));
    expect(
      safetyHtml,
      contains('does not erase pages in your browser history'),
    );
    expect(CopyRules.checkDyslexiaHtml('safety.html', safetyHtml), isEmpty);

    for (final entry in {
      'privacy.html': CivicPages.buildPrivacyDocument(
        stylesheetHref: '/styles.css',
      ),
      'rate_limited.html': CivicPages.buildRateLimitedDocument(
        stylesheetHref: '/styles.css',
      ),
      'not_found.html': CivicPages.buildNotFoundDocument(
        stylesheetHref: '/styles.css',
      ),
    }.entries) {
      final html = renderHtmlDocument(entry.value);
      expect(html, isNot(contains('<script')));
      expect(CopyRules.checkDyslexiaHtml(entry.key, html), isEmpty);
    }
  });

  test('renders Step 5 safety kickers, accessible channel links, SMS body, drawers, Spanish banner, and repo links', () {
    final spanishVector = const DecisionVector(
      residenceState: StateDistribution(
        utah: 0.95,
        idaho: 0.02,
        montana: 0.0,
        wyoming: 0.0,
        other: 0.03,
        unclear: 0.0,
      ),
      birthState: StateDistribution.allUnclear,
      languageChoice: 'spanish',
      languageConfidence: 0.92,
      immediateDanger: 0.0,
      aboutChild: 0.0,
      goalLegalName: 0.9,
      goalLicenseId: 0.0,
      goalBirthCert: 0.0,
      goalSsn: 0.0,
      goalPassport: 0.0,
      goalProtectiveOrder: 0.0,
      doneCourtOrder: 0.0,
      doneDivorceDecree: 0.0,
      doneSsnUpdate: 0.0,
      doneMarriageCert: 0.0,
      feeBarrier: 0.0,
      privacyPubFear: 0.0,
      missingDocsBarrier: 0.85,
      overwhelmScore: 1,
      overwhelmConfidence: 0.9,
    );

    final hotlineCard = _sampleCard(
      id: 'us_national_safety_support',
      state: CivicState.us,
      service: CivicServiceId.protectiveOrderSafety,
      office: 'The National Domestic Violence Hotline',
      hasFeeWaiver: false,
      contactChannels: const [
        CardContactChannel(
          type: ContactChannelType.voice,
          label: 'Phone',
          value: '1-800-799-7233',
        ),
        CardContactChannel(
          type: ContactChannelType.sms,
          label: 'Text START to 88788',
          value: '88788',
          smsBody: 'START',
        ),
        CardContactChannel(
          type: ContactChannelType.webchat,
          label: 'Open 24/7 confidential web chat',
          value: 'https://www.thehotline.org/',
        ),
      ],
    );
    final crisisCard = _sampleCard(
      id: 'us_crisis_lifeline_988',
      state: CivicState.us,
      service: CivicServiceId.crisisSupport,
      office: '988 Suicide and Crisis Lifeline',
      hasFeeWaiver: false,
    );
    final utProtectiveCard = _sampleCard(
      id: 'ut_protective_order_safety',
      state: CivicState.ut,
      service: CivicServiceId.protectiveOrderSafety,
      office: 'Utah District Court',
      hasFeeWaiver: false,
    );

    final dvSafetyHtml = renderHtmlDocument(
      CivicPages.buildSafetyDocument(
        stylesheetHref: '/styles.css',
        card: hotlineCard,
        secondaryCard: crisisCard,
        isSelfHarmCrisis: false,
        isSpanish: true,
        vectorToken: 'mock_token_123',
      ),
    );
    expect(dvSafetyHtml, contains('name="step" value="skip_safety"'));
    expect(dvSafetyHtml, contains('name="vec" value="mock_token_123"'));
    expect(dvSafetyHtml, contains('Show my guide (this is not about safety)'));
    expect(
      dvSafetyHtml,
      contains(
        '24/7 mental health crisis support - 988 Suicide and Crisis Lifeline',
      ),
    );
    expect(dvSafetyHtml, contains('Safety and 988 help'));
    expect(
      dvSafetyHtml,
      contains('https://www.thehotline.org/plan-for-safety/internet-safety/'),
    );
    expect(dvSafetyHtml, contains('href="sms:88788?&amp;body=START"'));
    expect(
      dvSafetyHtml,
      contains(
        '<a class="text-link text-link--md" href="https://www.thehotline.org/" rel="noopener noreferrer">Open 24/7 confidential web chat</a>',
      ),
    );
    expect(dvSafetyHtml, isNot(contains('>https://www.thehotline.org/</a>')));
    expect(dvSafetyHtml, contains('How to reach support'));
    expect(dvSafetyHtml, isNot(contains('Can I ask for a fee waiver?')));
    expect(dvSafetyHtml, contains('<h3 class="title-md">What to prepare</h3>'));
    expect(
      dvSafetyHtml,
      contains('<h3 class="title-md">What happens next</h3>'),
    );
    expect(
      dvSafetyHtml,
      contains('<h3 class="title-md">How to reach support</h3>'),
    );
    expect(dvSafetyHtml, contains('<div class="notice-banner" lang="es"'));
    expect(dvSafetyHtml, contains('1-888-683-0009'));

    final crisisWithHotlineSecondaryHtml = renderHtmlDocument(
      CivicPages.buildSafetyDocument(
        stylesheetHref: '/styles.css',
        card: crisisCard,
        secondaryCard: hotlineCard,
        isSelfHarmCrisis: true,
      ),
    );
    expect(
      crisisWithHotlineSecondaryHtml,
      contains(
        '24/7 confidential safety advocacy - The National Domestic Violence Hotline',
      ),
    );

    final hotlineWithUtahSecondaryHtml = renderHtmlDocument(
      CivicPages.buildSafetyDocument(
        stylesheetHref: '/styles.css',
        card: hotlineCard,
        secondaryCard: utProtectiveCard,
        resolvedState: CivicState.ut,
      ),
    );
    expect(
      hotlineWithUtahSecondaryHtml,
      contains('State court protective order (Utah) - Utah District Court'),
    );

    final cardWithMissingDocs = _sampleCard(
      missingDocumentsGuidance: 'If your photo ID is expired or missing, bring two secondary records.',
    );
    final dynamicPassHtml = renderHtmlDocument(
      CivicPages.buildRoutePassDocument(
        stylesheetHref: '/styles.css',
        resolution: RoutePassResolution(
          vector: spanishVector,
          routingReason: 'Spanish missing docs test',
          residenceState: CivicState.ut,
          birthState: null,
          stepToday: cardWithMissingDocs,
          parkedSteps: const [],
          showCalmBanner: false,
          openFeeWaiver: false,
          openPrivacySafety: false,
          openBeforeYouStart: true,
          aboutChild: false,
          unclearCourtNote: false,
        ),
        isStaticGuide: false,
      ),
    );
    expect(dynamicPassHtml, contains('Missing your ID or court papers?'));
    expect(dynamicPassHtml, isNot(contains('Before you start checklist')));
    expect(
      dynamicPassHtml,
      contains('Direct link to save or share this guide'),
    );
    expect(dynamicPassHtml, contains('<div class="notice-banner" lang="es"'));
    expect(
      dynamicPassHtml,
      contains('<h1 class="headline-lg">${cardWithMissingDocs.title}</h1>'),
    );
    expect(
      dynamicPassHtml,
      contains('<h2 class="title-md">What to prepare</h2>'),
    );
    expect(
      dynamicPassHtml,
      isNot(contains('<h3 class="title-md">What to prepare</h3>')),
    );

    final staticPassHtml = renderHtmlDocument(
      CivicPages.buildRoutePassDocument(
        stylesheetHref: '/styles.css',
        resolution: RoutePassResolution(
          vector: spanishVector,
          routingReason: 'Static test',
          residenceState: CivicState.ut,
          birthState: null,
          stepToday: cardWithMissingDocs,
          parkedSteps: const [],
          showCalmBanner: false,
          openFeeWaiver: false,
          openPrivacySafety: false,
          openBeforeYouStart: false,
          aboutChild: false,
          unclearCourtNote: false,
        ),
        isStaticGuide: true,
      ),
    );
    expect(
      staticPassHtml,
      isNot(contains('Direct link to save or share this guide')),
    );

    final tiebreakHtml = renderHtmlDocument(
      CivicPages.buildTiebreakDocument(
        stylesheetHref: '/styles.css',
        resolution: TiebreakResolution(
          vector: spanishVector,
          routingReason: 'Ambiguous court step',
          resolvedState: CivicState.ut,
        ),
      ),
    );
    expect(
      tiebreakHtml,
      contains('<input type="hidden" name="step" value="tiebreak">'),
    );

    final outOfScopeHtml = renderHtmlDocument(
      CivicPages.buildOutOfScopeDocument(
        stylesheetHref: '/styles.css',
        resolution: OutOfScopeResolution(
          vector: spanishVector,
          routingReason: 'Out of scope link check',
          requestedState: CivicState.other,
          federalCards: [
            _sampleCard(id: 'us_passport_name_update', state: CivicState.us),
          ],
        ),
      ),
    );
    expect(outOfScopeHtml, contains('https://www.usa.gov/state-governments'));

    final directoryHtml = renderHtmlDocument(
      CivicPages.buildDirectoryDocument(
        stylesheetHref: '/styles.css',
        cards: [_sampleCard()],
      ),
    );
    expect(directoryHtml, isNot(contains('static HTML')));

    final howHtml = renderHtmlDocument(
      CivicPages.buildHowItWorksDocument(stylesheetHref: '/styles.css'),
    );
    expect(howHtml, contains('https://github.com/radiofreelove/civicdesk'));

    final privacyHtml = renderHtmlDocument(
      CivicPages.buildPrivacyDocument(stylesheetHref: '/styles.css'),
    );
    expect(privacyHtml, contains('https://github.com/radiofreelove/civicdesk'));
  });

  test('every CivicPages document obeys UK Home Office copy rules on paragraphs and CTAs', () {
    const baseVector = DecisionVector(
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
      immediateDanger: 0.0,
      aboutChild: 0.0,
      goalLegalName: 0.9,
      goalLicenseId: 0.2,
      goalBirthCert: 0.0,
      goalSsn: 0.2,
      goalPassport: 0.0,
      goalProtectiveOrder: 0.0,
      doneCourtOrder: 0.0,
      doneDivorceDecree: 0.0,
      doneSsnUpdate: 0.0,
      doneMarriageCert: 0.0,
      feeBarrier: 0.9,
      privacyPubFear: 0.9,
      missingDocsBarrier: 0.9,
      overwhelmScore: 3,
      overwhelmConfidence: 0.9,
    );

    final sampleUtah = _sampleCard(
      missingDocumentsGuidance:
          'Bring two secondary records if your photo ID is missing.',
    );
    final samplePark = _sampleCard(
      id: 'us_social_security_name_update',
      state: CivicState.us,
      service: CivicServiceId.socialSecurityUpdate,
      office: 'Social Security Administration',
      title: 'Update your name with Social Security',
      hasFeeWaiver: false,
    );
    final sampleSafety = _sampleCard(
      id: 'us_national_safety_support',
      state: CivicState.us,
      service: CivicServiceId.protectiveOrderSafety,
      office: 'The National Domestic Violence Hotline',
      title: 'Reach confidential domestic violence support',
      hasFeeWaiver: false,
    );
    final sampleCrisis = _sampleCard(
      id: 'us_crisis_lifeline_988',
      state: CivicState.us,
      service: CivicServiceId.crisisSupport,
      office: '988 Suicide and Crisis Lifeline',
      title: 'Reach the 988 Suicide and Crisis Lifeline',
      hasFeeWaiver: false,
    );

    final docs = <String, UiElement>{
      'front_door': CivicPages.buildFrontDoorDocument(
        stylesheetHref: '/styles.css',
        errorNotice: 'Write what you need before continuing.',
        infoNoticeTitle: 'No saved answers in this web address',
        infoNotice: 'CivicDesk never puts your answers into a web address.',
      ),
      'state_choice': CivicPages.buildStateChoiceDocument(
        stylesheetHref: '/styles.css',
        resolution: const StateChoiceResolution(
          vector: baseVector,
          routingReason: 'Need state',
          topGuess: 'unclear',
        ),
        errorNotice: 'Choose a state option before continuing.',
      ),
      'tiebreak': CivicPages.buildTiebreakDocument(
        stylesheetHref: '/styles.css',
        resolution: const TiebreakResolution(
          vector: baseVector,
          routingReason: 'Ambiguous court step',
          resolvedState: CivicState.ut,
        ),
        errorNotice: 'Pick one option below before continuing.',
      ),
      'out_of_scope': CivicPages.buildOutOfScopeDocument(
        stylesheetHref: '/styles.css',
        resolution: OutOfScopeResolution(
          vector: baseVector,
          routingReason: 'Out of scope',
          requestedState: CivicState.other,
          federalCards: [samplePark],
          optionalBirthCard: _sampleCard(
            id: 'id_birth_certificate_amendment',
            state: CivicState.id,
            service: CivicServiceId.birthCertificateAmendment,
          ),
          unclearBirthState: true,
        ),
      ),
      'route_pass': CivicPages.buildRoutePassDocument(
        stylesheetHref: '/styles.css',
        resolution: RoutePassResolution(
          vector: baseVector,
          routingReason: 'Pass test',
          residenceState: CivicState.ut,
          birthState: null,
          stepToday: sampleUtah,
          parkedSteps: [samplePark],
          showCalmBanner: true,
          openFeeWaiver: true,
          openPrivacySafety: true,
          openBeforeYouStart: true,
          aboutChild: true,
          unclearCourtNote: true,
          unmappedBirthState: true,
        ),
      ),
      'safety_dv': CivicPages.buildSafetyDocument(
        stylesheetHref: '/styles.css',
        card: sampleSafety,
        secondaryCard: sampleCrisis,
        isSelfHarmCrisis: false,
        resolvedState: CivicState.ut,
        vectorToken: 'mock_token_123',
      ),
      'safety_crisis': CivicPages.buildSafetyDocument(
        stylesheetHref: '/styles.css',
        card: sampleCrisis,
        secondaryCard: sampleSafety,
        isSelfHarmCrisis: true,
        isStaticHub: true,
      ),
      'directory': CivicPages.buildDirectoryDocument(
        stylesheetHref: '/styles.css',
        cards: [sampleUtah, samplePark, sampleSafety, sampleCrisis],
      ),
      'how_it_works': CivicPages.buildHowItWorksDocument(
        stylesheetHref: '/styles.css',
      ),
      'privacy': CivicPages.buildPrivacyDocument(stylesheetHref: '/styles.css'),
      'rate_limited': CivicPages.buildRateLimitedDocument(
        stylesheetHref: '/styles.css',
      ),
      'not_found': CivicPages.buildNotFoundDocument(
        stylesheetHref: '/styles.css',
      ),
    };

    for (final entry in docs.entries) {
      final paragraphs = <(String, bool)>[];
      final ctas = <String>[];

      void walk(UiNode node, {bool inSpanish = false}) {
        if (node is! UiElement) {
          return;
        }
        final spanishHere = inSpanish || node.attributes['lang'] == 'es';
        final cls = node.className ?? '';
        if (node.tag == 'p') {
          final text = _flattenNodeText(node)
              .replaceAll(RegExp(r'\s+'), ' ')
              .trim();
          if (text.isNotEmpty) {
            paragraphs.add((text, spanishHere));
          }
        } else if (node.tag == 'button' ||
            (node.tag == 'a' &&
                (cls.contains('btn-primary') ||
                    cls.contains('btn-secondary') ||
                    cls.contains('btn-danger') ||
                    cls.contains('quick-exit-btn')))) {
          final label = _flattenNodeText(node)
              .replaceAll(RegExp(r'\s+'), ' ')
              .trim();
          if (label.isNotEmpty) {
            ctas.add(label);
          }
        }
        for (final child in node.children) {
          walk(child, inSpanish: spanishHere);
        }
      }

      walk(entry.value);

      for (var i = 0; i < paragraphs.length; i++) {
        final (text, isSpanish) = paragraphs[i];
        final field = '${entry.key}.p[$i]';
        final findings = isSpanish
            ? CopyRules.checkHouseStyle(field, text)
            : CopyRules.checkStandaloneText(field, text);
        expect(
          findings,
          isEmpty,
          reason:
              '$field failed CopyRules on "$text": ${findings.map((f) => '${f.ruleId}: ${f.message}').join('; ')}',
        );
      }

      for (var i = 0; i < ctas.length; i++) {
        final label = ctas[i];
        final field = '${entry.key}.cta[$i]';
        final findings = CopyRules.checkDescriptiveCta(field, label);
        expect(
          findings,
          isEmpty,
          reason:
              '$field failed CopyRules CTA check on "$label": ${findings.map((f) => f.message).join('; ')}',
        );
      }
    }
  });
}

String _flattenNodeText(UiNode node) {
  return switch (node) {
    UiText(:final text) => text,
    UiRawSvg() => '',
    UiElement(:final children) => children.map(_flattenNodeText).join(),
  };
}
