import 'package:civicdesk_decide/civicdesk_decide.dart';
import 'package:civicdesk_model/civicdesk_model.dart';
import 'package:civicdesk_rules/civicdesk_rules.dart';
import 'package:civicdesk_ui/civicdesk_ui.dart';
import 'package:test/test.dart';

RouteCard _sampleCard({
  String id = 'ut_adult_name_change',
  CivicState state = CivicState.ut,
  CivicServiceId service = CivicServiceId.courtNameChange,
}) {
  return RouteCard(
    id: id,
    slug: id,
    state: state,
    service: service,
    status: CardStatus.verified,
    lastChecked: '2026-12-18',
    title: 'Ask the Utah district court for a name change order',
    summary: 'File your forms in the Utah county where you live.',
    office: 'Utah District Court',
    feeSummary: r'$375 filing fee ($0 with approved fee waiver)',
    typicalTimeline: '4 to 8 weeks',
    ctaLabel: 'Open Utah Courts name change guide',
    officialUrl: 'https://www.utcourts.gov/en/self-help/case-categories/family/name-change.html',
    officialDomain: 'www.utcourts.gov',
    whatHappensNext: 'A hearing happens within 4 to 8 weeks.',
    feeWaiverGuidance: 'Include the free fee waiver form.',
    privacyAndSafetyGuidance: 'Utah does not ask for newspaper notice.',
    beforeYouStartItems: const ['Photo ID', 'Certified petition'],
    contactChannels: const [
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
        value: 'https://www.utcourts.gov/en/self-help/services/contact.html',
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
}
