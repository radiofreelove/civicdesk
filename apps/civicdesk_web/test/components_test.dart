import 'package:civicdesk_core/civicdesk_core.dart';
import 'package:civicdesk_web/civicdesk_web.dart';
import 'package:test/test.dart';

void main() {
  const assets = AssetPaths(
    cssHref: '/assets/site.test.css',
    themeInitJsHref: '/assets/theme-init.test.js',
    jsHref: '/assets/app.test.js',
    buildStamp: 'Dec 2, 2026 · deadbeef',
  );

  group('JasprStaticRenderer & Core Web Components', () {
    test('renders AboutPage with strict CSP, color-scheme meta, ThemeSwitcher, and zero inline styles', () async {
      final html = await JasprStaticRenderer.renderDocument(
        const AboutPage(assets: assets),
      );
      expect(html, contains('<!DOCTYPE html>'));
      expect(html, contains('<meta name="color-scheme" content="light dark"'));
      expect(html, contains('<meta name="referrer" content="no-referrer"'));
      expect(html, isNot(contains('<base ')));
      expect(html, isNot(contains('<style')));
      expect(html, contains('data-cd-theme-menu="true"'));
      expect(html, contains('Theme: System'));
      expect(html, contains('Solar Auto'));
      expect(html, contains('data-cd-solar-lat="44.9429"'));
      expect(
        html,
        contains('<script src="/assets/theme-init.test.js"></script>'),
      );
      expect(
        html.indexOf('/assets/theme-init.test.js'),
        lessThan(html.indexOf('/assets/site.test.css')),
      );
      expect(html, contains('href="/assets/site.test.css"'));
      expect(html, contains('src="/assets/app.test.js"'));
      expect(html, isNot(contains('data-cd-exit="true"')));
    });

    test('renders compiled structural CSS with light, dark, forced-colors, and print locks', () {
      final css = CivicStylesheet.compile();
      expect(css, contains('color-scheme:light dark'));
      expect(css, contains('@media screen and (prefers-color-scheme:dark)'));
      expect(css, contains(':root[data-theme="dark"]'));
      expect(css, contains(':root[data-theme="light"]'));
      expect(css, contains('@media (forced-colors:active)'));
      expect(css, contains('@media print'));
      expect(css, contains(CivicDesignTokens.dark.bgPage));
      expect(css, contains(CivicDesignTokens.light.bgPage));
      // QR quiet zone and printable flyer stay white even in Dark Mode
      expect(css, contains('.cd-qr-box{'));
      expect(css, contains('.cd-flyer{color-scheme:only light;'));
      expect(css, contains('background:#FFFFFF'));
    });

    test(
      'compactHtml preserves comma-space between code elements on OpenRulesPage',
      () async {
        final html = await JasprStaticRenderer.renderDocument(
          const OpenRulesPage(
            facts: [],
            concepts: [],
            workflowCount: 4,
            caseCount: 34,
            assets: assets,
          ),
        );
        expect(
          html,
          contains(
            "<code>Content-Security-Policy: default-src 'self'</code>, <code>Referrer-Policy: no-referrer</code>, and",
          ),
        );
      },
    );

    test('navKeyForRoute scopes About active state off /helpers/ routes', () {
      expect(navKeyForRoute('/about/'), NavKey.about);
      expect(navKeyForRoute('/helpers/'), NavKey.none);
      expect(navKeyForRoute('/helpers/flyer/'), NavKey.none);
      expect(navKeyForRoute('/bridges/'), NavKey.bridges);
      expect(navKeyForRoute('/open/'), NavKey.open);
      expect(navKeyForRoute('/or/benefits/'), NavKey.topics);
    });

    test(
      'TopicTileGrid deduplicates HomePage and NotFoundPage tiles',
      () async {
        const sampleWorkflow = RuleWorkflow(
          workflowId: 'us-or-sample',
          homeOrder: 1,
          domain: DomainId.benefits,
          jurisdiction: 'us-or',
          jurisdictionLabel: 'Oregon',
          slug: 'or/sample',
          title: 'Sample Workflow',
          shortTitle: 'Sample Topic',
          homeCue: 'Short cue',
          summaryLine: 'Sample summary line for testing.',
          icon: IconName.health,
          safetySensitive: false,
          effectiveFrom: '2026-01-01',
          effectiveTo: null,
          lastVerified: '2026-12-01',
          triageQuestions: [],
          criteria: [],
        );
        final homeHtml = await JasprStaticRenderer.renderDocument(
          const HomePage(workflows: [sampleWorkflow], assets: assets),
        );
        final notFoundHtml = await JasprStaticRenderer.renderDocument(
          const NotFoundPage(workflows: [sampleWorkflow], assets: assets),
        );
        final aboutHtml = await JasprStaticRenderer.renderDocument(
          const AboutPage(assets: assets),
        );
        expect(homeHtml, contains('href="/or/sample/"'));
        expect(notFoundHtml, contains('href="/or/sample/"'));
        expect(homeHtml, contains('Reuse one benefit letter'));
        expect(homeHtml, isNot(contains('Skip repeat checks, fees')));
        expect(notFoundHtml, contains('Skip repeat checks and fees'));
        expect(aboutHtml, contains('>rocicorp@muse.ai</a>'));
        expect(
          aboutHtml,
          isNot(contains('Email rule error (rocicorp@muse.ai)')),
        );
      },
    );

    test(
      'ActionPassBlock Layer 2 PacketPrepDrawer, OpenRulesPage Drift Log, and Algedonic prefill URLs render cleanly',
      () async {
        const sampleWorkflow = RuleWorkflow(
          workflowId: 'us-or-sample-id',
          homeOrder: 1,
          domain: DomainId.courtsAndRecords,
          jurisdiction: 'us-or',
          jurisdictionLabel: 'Oregon',
          slug: 'or/id-records',
          title: 'Oregon ID Roadmap',
          shortTitle: 'Name & ID',
          homeCue: 'Orders, SSA, DMV',
          summaryLine: 'Summary',
          icon: IconName.idCard,
          safetySensitive: true,
          effectiveFrom: '2026-01-01',
          effectiveTo: null,
          lastVerified: '2026-12-03',
          triageQuestions: [],
          criteria: [],
        );
        const sampleForm = FormDefinition(
          formId: 'or-ojd-fee-waiver',
          title: 'Fee Waiver Packet',
          shortTitle: 'Fee waiver',
          targetType: FormTargetType.officialAcroformPdf,
          jurisdiction: 'us-or',
          workflowIds: ['us-or-sample-id'],
          cite: 'ORS 21.682',
          sourceUrl: 'https://www.courts.oregon.gov/forms/Pages/fee-waiver.aspx',
          sourceRetrieved: '2026-12-03',
          bundledPdfAsset: '/assets/forms/Gen-FeeWaiver-Applic-Decl.pdf',
          bundledPdfSha256:
              'da6483363ee0e4f116cfbf1fb6bcb66d44d9c9364301f823477f374d49886bc8',
          safetySensitive: false,
          requiredFields: ['applicant_full_name'],
          redactedByDefaultFields: [],
          fields: [
            FormFieldSpec(
              fieldId: 'applicant_full_name',
              label: 'Applicant full name',
              portalFieldLabel: 'Applicant Name',
              inputType: FormFieldInputType.text,
              factRef: 'legal_identity_and_name_order',
            ),
          ],
        );
        const sampleDrift = DriftEntry(
          driftId: 'sample-drift',
          workflowId: 'us-or-sample-id',
          criterionId: 'sample_crit',
          observedDate: '2026-12-01',
          actorType: DriftActorType.courtClerk,
          actorLabel: 'Circuit Court Counter',
          observedPractice: 'Clerk demanded extra paystubs.',
          legalRequirement: 'Benefit letter suffices under ORS 21.682.',
          cite: 'ORS 21.682',
          sourceUrl: 'https://www.courts.oregon.gov/forms/Pages/fee-waiver.aspx',
          resolutionStatus: DriftResolutionStatus.resolvedInRules,
          resolutionSummary: 'Added cover sheet.',
          conformanceTestCase: 'OR-FAM-01',
        );

        final passHtml = await JasprStaticRenderer.renderDocument(
          ActionPassPage(
            workflow: sampleWorkflow,
            evaluation: evaluateWorkflow(
              sampleWorkflow,
              const {},
              '2026-12-03',
              const {},
            ),
            chips: const [],
            passId: 'test',
            routePath: '/or/id-records/',
            forms: const [sampleForm],
            assets: assets,
          ),
        );
        expect(passHtml, contains('data-cd-packet="true"'));
        expect(passHtml, contains('data-form-ids="or-ojd-fee-waiver"'));
        expect(passHtml, contains('href="/assets/forms/Gen-FeeWaiver-Applic-Decl.pdf"'));
        expect(passHtml, contains('data-cd-pass-print="true"'));
        expect(passHtml, isNot(contains('browser RAM')));
        expect(passHtml, contains('lines filled'));
        expect(
          passHtml.indexOf('Shelter, rent &amp; local help: call'),
          lessThan(passHtml.indexOf('Legal aid:')),
        );

        final qHtml = await JasprStaticRenderer.renderDocument(
          const QuestionPage(
            workflow: sampleWorkflow,
            question: TriageQuestion(
              id: 'q2',
              prompt: 'Do you have a benefit letter?',
              options: [
                TriageOption(
                  value: 'yes',
                  label: 'Have benefit letter',
                  icon: IconName.check,
                ),
              ],
            ),
            stepNumber: 2,
            totalSteps: 2,
            backHref: '/or/id-records/',
            optionHrefs: {'yes': '/or/id-records/yes/'},
            routePath: '/or/id-records/step2/',
            assets: assets,
          ),
        );
        expect(qHtml, contains('Question 2 of 2'));
        expect(qHtml, isNot(contains('Step 2 of 2')));

        final mixedAuthHtml = await JasprStaticRenderer.renderDocument(
          const CivicLayout(
            title: 'Mixed Test',
            description: 'Desc',
            safetySensitive: false,
            surface: 'reference',
            routePath: '/test/',
            assets: assets,
            children: [
              PassHeaderAuthority(
                modes: [DecisionMode.ruleBound, DecisionMode.judgmentBound],
                primary: DecisionMode.judgmentBound,
              ),
            ],
          ),
        );
        expect(mixedAuthHtml, contains('Mixed rule types'));
        expect(
          mixedAuthHtml,
          contains('Steps below: Case-by-case \u00B7 Set by law.'),
        );
        expect(mixedAuthHtml, isNot(contains('Varies by step')));
        expect(mixedAuthHtml, isNot(contains('See each step below.')));

        final openHtml = await JasprStaticRenderer.renderDocument(
          const OpenRulesPage(
            facts: [],
            concepts: [],
            workflowCount: 5,
            caseCount: 58,
            forms: [sampleForm],
            driftEntries: [sampleDrift],
            assets: assets,
          ),
        );
        expect(openHtml, contains('id="drift"'));
        expect(openHtml, contains('OR-FAM-01'));
        expect(openHtml, contains('Verified agency &amp; counter drift log'));

        final url = buildMismatchUrl(
          routePath: '/or/id-records/',
          workflowId: 'us-or-id-records-core',
          lastVerified: '2026-12-03',
          citation: 'ORS 21.682',
        );
        final parsed = Uri.parse(url);
        expect(parsed.queryParameters['workflow'], equals('us-or-id-records-core'));
        expect(
          parsed.queryParameters['title'],
          equals('Rule mismatch: us-or-id-records-core'),
        );
      },
    );
  });
}
