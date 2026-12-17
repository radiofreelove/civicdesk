import 'package:civicdesk_decide/civicdesk_decide.dart';
import 'package:civicdesk_model/civicdesk_model.dart';
import 'package:civicdesk_rules/civicdesk_rules.dart';
import 'package:civicdesk_ui/civicdesk_ui.dart';
import 'package:test/test.dart';

RouteCard _sampleCard() {
  return const RouteCard(
    id: 'ut_adult_name_change',
    slug: 'adult-name-change',
    state: CivicState.ut,
    service: CivicServiceId.courtNameChange,
    status: CardStatus.verified,
    lastChecked: '2026-12-17',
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
    beforeYouStartItems: ['Photo ID', 'Background clearance letter'],
    contactChannels: [],
  );
}

void main() {
  test('renders zero-JS front door and Route Pass with auto night mode', () {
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
    expect(frontHtml, contains('Leave this site fast'));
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
          ),
          routingReason: 'Test pass',
          residenceState: CivicState.ut,
          birthState: CivicState.ut,
          stepToday: _sampleCard(),
          parkedSteps: const [],
          showCalmBanner: true,
          openFeeWaiver: true,
          openPrivacySafety: false,
          openBeforeYouStart: false,
          aboutChild: false,
          unclearCourtNote: false,
        ),
      ),
    );
    expect(passHtml, contains('drawer is-highlighted'));
    expect(passHtml, isNot(contains('<script')));
    expect(CopyRules.checkDyslexiaHtml('pass.html', passHtml), isEmpty);
  });
}
