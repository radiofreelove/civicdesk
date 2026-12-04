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
  });
}
