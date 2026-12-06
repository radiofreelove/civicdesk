import 'dart:convert';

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
        expect(aboutHtml, contains('>editor@civicdesk.net</a>'));
        expect(aboutHtml, contains('maintained by <strong>the Editor</strong>'));
        expect(
          aboutHtml,
          isNot(contains('Email rule error (editor@civicdesk.net)')),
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
            canonicalPath: '/test/',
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
          routePath: '/or/benefits/renewal/yes/',
          workflowId: 'us-or-benefits-core',
          citation: '42 C.F.R. 435.916',
        );
        final parsed = Uri.parse(url);
        expect(parsed.queryParameters['workflow'], equals('us-or-benefits-core'));
        expect(
          parsed.queryParameters['title'],
          equals('Rule mismatch: us-or-benefits-core'),
        );
        expect(
          parsed.queryParameters['citation'],
          equals('42 C.F.R. 435.916'),
        );

        final safetyUrl = buildMismatchUrl(
          routePath: '/or/id-records/',
          workflowId: 'us-or-id-records-core',
          citation: 'ORS 21.682',
          safetySensitive: true,
        );
        expect(
          safetyUrl,
          equals(
            'https://github.com/radiofreelove/civicdesk/issues/new?template=rule-mismatch.yml',
          ),
        );

        final safetyEmail = buildEmailMismatchUrl(
          routePath: '/or/id-records/',
          workflowId: 'us-or-id-records-core',
          citation: 'ORS 21.682',
          safetySensitive: true,
        );
        expect(safetyEmail, startsWith('mailto:editor@civicdesk.net?'));
        expect(safetyEmail, contains('no%20personal%20details'));
        expect(safetyEmail, isNot(contains('us-or-id-records-core')));
        expect(safetyEmail, isNot(contains('%2For%2Fid-records%2F')));
        expect(safetyEmail, isNot(contains('ORS%2021.682')));
      },
    );

    test(
      'SafetySinglePage encodes multi-value show_if arrays in data-cd-questions',
      () async {
        const utWorkflow = RuleWorkflow(
          workflowId: 'us-ut-id-records-core',
          homeOrder: 4,
          domain: DomainId.courtsAndRecords,
          jurisdiction: 'us-ut',
          jurisdictionLabel: 'Utah',
          slug: 'ut/id-records',
          title: 'Utah Name, Sex Designation & ID Roadmap',
          shortTitle: 'Name & ID',
          homeCue: 'Name, sex marker, \$0 ID',
          summaryLine: 'Summary',
          icon: IconName.idCard,
          safetySensitive: true,
          effectiveFrom: '2026-01-01',
          effectiveTo: null,
          lastVerified: '2026-12-05',
          triageQuestions: [
            TriageQuestion(
              id: 'id_goal',
              prompt: 'What do you want to update?',
              options: [
                TriageOption(
                  value: 'court_name',
                  label: 'Legal name change',
                  icon: IconName.scale,
                ),
                TriageOption(
                  value: 'sex_designation',
                  label: 'Sex designation order',
                  icon: IconName.document,
                ),
                TriageOption(
                  value: 'free_homeless_id',
                  label: 'Free homeless ID',
                  icon: IconName.key,
                ),
              ],
            ),
            TriageQuestion(
              id: 'has_benefit_letter',
              prompt: 'Do you have Utah Medicaid, SNAP, FEP, or SSI?',
              showIf: {
                'in': [
                  {'var': 'id_goal'},
                  ['court_name', 'sex_designation'],
                ],
              },
              options: [
                TriageOption(
                  value: 'yes',
                  label: 'Have benefit letter',
                  icon: IconName.check,
                ),
                TriageOption(
                  value: 'no',
                  label: 'No benefit letter',
                  icon: IconName.document,
                ),
              ],
            ),
          ],
          criteria: [],
        );

        final eval = evaluateWorkflow(
          utWorkflow,
          const {'id_goal': 'sex_designation', 'has_benefit_letter': 'yes'},
          '2026-12-05',
          const {},
        );
        final html = await JasprStaticRenderer.renderDocument(
          SafetySinglePage(
            workflow: utWorkflow,
            passes: [
              SafetyPassBranch(
                headingLabel: 'Legal name change',
                summaryLabel: 'Legal name change',
                passId: 'p1',
                evaluation: eval,
                answers: const {'id_goal': 'court_name', 'has_benefit_letter': 'yes'},
              ),
              SafetyPassBranch(
                headingLabel: 'Sex designation order',
                summaryLabel: 'Sex designation order',
                passId: 'p2',
                evaluation: eval,
                answers: const {'id_goal': 'sex_designation', 'has_benefit_letter': 'yes'},
              ),
            ],
            routePath: '/ut/id-records/',
            assets: assets,
          ),
        );
        final match = RegExp(r'data-cd-questions="([^"]+)"').firstMatch(html);
        expect(match, isNotNull);
        final decoded = match!
            .group(1)!
            .replaceAll('&quot;', '"')
            .replaceAll('&#39;', "'")
            .replaceAll('&amp;', '&');
        final parsed = jsonDecode(decoded) as List<dynamic>;
        final secondQ = parsed[1] as Map<String, dynamic>;
        expect(
          secondQ['visibleWhen'],
          equals({
            'id_goal': ['court_name', 'sex_designation'],
          }),
        );
      },
    );

    test(
      'emits canonical links, OpenGraph/Twitter preview meta tags, and strictly scoped JSON-LD on / and /open/',
      () async {
        const safetyWorkflow = RuleWorkflow(
          workflowId: 'us-or-safety-options',
          homeOrder: 5,
          domain: DomainId.familyLaw,
          jurisdiction: 'us-or',
          jurisdictionLabel: 'Oregon',
          slug: 'or/safety-options',
          title: 'Oregon Protection Orders & Lease Safety',
          shortTitle: 'Lease & Safety',
          homeCue: 'Protection, exit, locks',
          summaryLine:
              'Request a \$0 2-year FAPA order, end a lease in 14 days with \$0 break fees, or change locks.',
          icon: IconName.shield,
          safetySensitive: true,
          effectiveFrom: '2024-01-01',
          effectiveTo: null,
          lastVerified: '2026-12-03',
          triageQuestions: [],
          criteria: [],
        );

        final homeHtml = await JasprStaticRenderer.renderDocument(
          const HomePage(workflows: [safetyWorkflow], assets: assets),
        );
        expect(
          homeHtml,
          contains('href="https://civicdesk.net/"'),
        );
        expect(homeHtml, contains('rel="canonical"'));
        expect(
          homeHtml,
          contains('property="og:url" content="https://civicdesk.net/"'),
        );
        expect(homeHtml, contains('property="og:site_name" content="CivicDesk"'));
        expect(homeHtml, contains('property="og:type" content="website"'));
        expect(
          homeHtml,
          contains(
            'property="og:image" content="https://civicdesk.net/assets/og-card.png"',
          ),
        );
        expect(homeHtml, contains('property="og:image:width" content="1200"'));
        expect(homeHtml, contains('property="og:image:height" content="630"'));
        expect(
          homeHtml,
          contains(
            'property="og:image:alt" content="CivicDesk: Free, plain-language Oregon legal steps, deadlines, and benefit bridges."',
          ),
        );
        expect(
          homeHtml,
          contains('name="twitter:card" content="summary_large_image"'),
        );

        final ldRe = RegExp(
          r'<script type="application/ld\+json">([^<]*)</script>',
        );
        final homeLdMatch = ldRe.firstMatch(homeHtml);
        expect(homeLdMatch, isNotNull);
        final homeLd =
            jsonDecode(homeLdMatch!.group(1)!) as Map<String, Object?>;
        expect(homeLd['@context'], equals('https://schema.org'));
        expect(homeLd['@type'], equals('WebSite'));
        expect(homeLd['name'], equals('CivicDesk'));
        expect(homeLd['url'], equals('https://civicdesk.net/'));
        expect(homeLd['isAccessibleForFree'], isTrue);
        expect(
          homeLd['license'],
          equals('https://creativecommons.org/licenses/by/4.0/'),
        );

        final openHtml = await JasprStaticRenderer.renderDocument(
          const OpenRulesPage(
            facts: [],
            concepts: [],
            workflowCount: 5,
            caseCount: 58,
            assets: assets,
          ),
        );
        expect(
          openHtml,
          contains('property="og:url" content="https://civicdesk.net/open/"'),
        );
        final openLdMatch = ldRe.firstMatch(openHtml);
        expect(openLdMatch, isNotNull);
        final openLd =
            jsonDecode(openLdMatch!.group(1)!) as Map<String, Object?>;
        expect(openLd['@context'], equals('https://schema.org'));
        expect(openLd['@type'], equals('Dataset'));
        expect(
          openLd['name'],
          equals('CivicDesk Open Civic Rules & Conformance Registry'),
        );
        expect(openLd['url'], equals('https://civicdesk.net/open/'));
        expect(openLd['isAccessibleForFree'], isTrue);
        expect(
          openLd['license'],
          equals('https://creativecommons.org/licenses/by/4.0/'),
        );
        final dist = openLd['distribution']! as Map<String, Object?>;
        expect(dist['@type'], equals('DataDownload'));
        expect(dist['contentUrl'], equals('https://civicdesk.net/v1/index.json'));
        expect(dist['encodingFormat'], equals('application/json'));

        // Safety route has canonical + OG tags and zero JSON-LD
        final safetyHtml = await JasprStaticRenderer.renderDocument(
          SafetySinglePage(
            workflow: safetyWorkflow,
            passes: [
              SafetyPassBranch(
                headingLabel: 'Lease & Safety',
                summaryLabel: 'Lease & Safety',
                passId: 'us-or-safety-options',
                evaluation: evaluateWorkflow(
                  safetyWorkflow,
                  const {},
                  '2026-12-03',
                  const {},
                ),
              ),
            ],
            routePath: '/or/safety-options/',
            assets: assets,
          ),
        );
        expect(
          safetyHtml,
          contains('href="https://civicdesk.net/or/safety-options/"'),
        );
        expect(
          safetyHtml,
          contains(
            'property="og:url" content="https://civicdesk.net/or/safety-options/"',
          ),
        );
        expect(safetyHtml, isNot(contains('application/ld+json')));

        // 404.html omits canonical & og:url and zero JSON-LD while keeping OG/Twitter preview tags
        final notFoundHtml = await JasprStaticRenderer.renderDocument(
          const NotFoundPage(workflows: [safetyWorkflow], assets: assets),
        );
        expect(notFoundHtml, isNot(contains('rel="canonical"')));
        expect(notFoundHtml, isNot(contains('property="og:url"')));
        expect(notFoundHtml, isNot(contains('application/ld+json')));
        expect(
          notFoundHtml,
          contains(
            'property="og:image" content="https://civicdesk.net/assets/og-card.png"',
          ),
        );
        expect(
          notFoundHtml,
          contains('name="twitter:card" content="summary_large_image"'),
        );

        // encodeSafeJsonLd escapes '<' and rejects disallowed Schema.org types
        final escaped = encodeSafeJsonLd({
          '@context': 'https://schema.org',
          '@type': 'WebSite',
          'description': '</script><img src=x>&',
        });
        expect(escaped, isNot(contains('<')));
        expect(escaped, isNot(contains('>')));
        expect(escaped, contains(r'\u003c/script\u003e'));
        expect(
          (jsonDecode(escaped) as Map<String, Object?>)['description'],
          equals('</script><img src=x>&'),
        );
        for (final forbidden in const [
          'GovernmentService',
          'GovernmentOrganization',
          'LegalService',
        ]) {
          expect(
            () => encodeSafeJsonLd({'@type': forbidden}),
            throwsArgumentError,
          );
        }
      },
    );
  });
}
