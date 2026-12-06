import 'package:civicdesk_core/civicdesk_core.dart';
import 'package:jaspr/dom.dart';
import 'package:jaspr/server.dart';

import 'icon_svg.dart';
import 'theme_switcher.dart';
import 'web_helpers.dart';

/// Root HTML5 document shell rendered via Jaspr static pre-rendering.
///
/// Enforces:
/// - `base: null` (so in-page `#anchor` links work without breaking relative paths)
/// - `<meta name="color-scheme" content="light dark">` for zero-FOUC OS dark mode
/// - Zero inline `<style>` and zero executable inline `<script>` (strict CSP `default-src 'self'`;
///   only non-executable `application/ld+json` data blocks when explicitly passed)
/// - Strictly scoped Quick Exit skip link + sticky bar ONLY when `safetySensitive: true`
class CivicLayout extends StatelessComponent {
  const CivicLayout({
    required this.title,
    required this.description,
    required this.safetySensitive,
    required this.surface,
    required this.routePath,
    required this.canonicalPath,
    required this.assets,
    required this.children,
    this.jsonLd,
    this.workflowId,
    this.jurisdiction = JurisdictionRegistry.defaultJurisdiction,
    this.states,
    this.stateRoutes = StateRoutePaths.singleStateRoot,
    this.steward = JurisdictionRegistry.steward,
    super.key,
  });

  final String title;
  final String description;
  final bool safetySensitive;
  final String surface;
  final String routePath;
  final String? canonicalPath;
  final AssetPaths assets;
  final List<Component> children;
  final Map<String, Object?>? jsonLd;
  final String? workflowId;
  final JurisdictionConfig jurisdiction;
  final List<JurisdictionConfig>? states;
  final StateRoutePaths stateRoutes;
  final SiteStewardConfig steward;

  static const String ogImageAlt =
      'CivicDesk: Free, plain-language legal steps, deadlines, and benefit bridges.';

  static const Set<String> _globalMultiStateRoutes = {
    '/open/',
    '/about/',
    '/about/rebuild/',
    '/404.html',
  };

  /// Formats one or more jurisdictions as an English list
  /// (e.g. `'Oregon, Washington, and Utah'`).
  static String formatJurisdictionList(List<JurisdictionConfig> states) {
    final names = states.map((state) => state.name).toList(growable: false);
    if (names.isEmpty) {
      return JurisdictionRegistry.defaultJurisdiction.name;
    }
    if (names.length == 1) return names.first;
    if (names.length == 2) return '${names[0]} and ${names[1]}';
    return '${names.sublist(0, names.length - 1).join(', ')}, and ${names.last}';
  }

  @override
  Component build(BuildContext context) {
    final effectiveStates = (states != null && states!.isNotEmpty)
        ? states!
        : (_globalMultiStateRoutes.contains(routePath) &&
                JurisdictionRegistry.allStates.length > 1
            ? JurisdictionRegistry.allStates
            : [jurisdiction]);
    final ogScopeLabel = formatJurisdictionList(effectiveStates);
    final activeNav = navKeyForRoute(routePath);
    final navItems = <(NavKey, String, String)>[
      (NavKey.topics, stateRoutes.topicsHref, 'Topics'),
      (NavKey.bridges, stateRoutes.bridgesHref, 'Reuse one benefit letter'),
      (NavKey.open, '/open/', 'Open rules'),
      (NavKey.about, '/about/', 'About'),
    ];

    final fullTitle = '$title | ${steward.siteName}';
    final baseOrigin = steward.siteOrigin.replaceFirst(RegExp(r'/+$'), '');
    final canonicalUrl = canonicalPath == null
        ? null
        : '$baseOrigin$canonicalPath';
    final ogImageUrl = '$baseOrigin/assets/og-card.png';

    final footerMismatchUrl = buildMismatchUrl(
      routePath: routePath,
      workflowId: workflowId,
      safetySensitive: safetySensitive,
      steward: steward,
    );
    final footerEmailUrl = buildEmailMismatchUrl(
      routePath: routePath,
      workflowId: workflowId,
      safetySensitive: safetySensitive,
      steward: steward,
    );
    final footerEmailLabel = safetySensitive
        ? 'Email rule error (no personal details)'
        : 'Email rule error (${steward.stewardEmail})';
    final footerMismatchLabel = safetySensitive
        ? 'Report on GitHub (no personal details)'
        : 'Report on GitHub';

    return Document(
      lang: 'en',
      base: null,
      title: fullTitle,
      viewport: 'width=device-width, initial-scale=1',
      meta: {
        'description': description,
        'referrer': 'no-referrer',
        'color-scheme': 'light dark',
      },
      styles: const [],
      head: [
        if (canonicalUrl != null) link(rel: 'canonical', href: canonicalUrl),
        meta(
          attributes: const {'property': 'og:site_name'},
          content: steward.siteName,
        ),
        const meta(
          attributes: {'property': 'og:type'},
          content: 'website',
        ),
        meta(
          attributes: const {'property': 'og:title'},
          content: fullTitle,
        ),
        meta(
          attributes: const {'property': 'og:description'},
          content: description,
        ),
        if (canonicalUrl != null)
          meta(
            attributes: const {'property': 'og:url'},
            content: canonicalUrl,
          ),
        meta(
          attributes: const {'property': 'og:image'},
          content: ogImageUrl,
        ),
        const meta(
          attributes: {'property': 'og:image:width'},
          content: '1200',
        ),
        const meta(
          attributes: {'property': 'og:image:height'},
          content: '630',
        ),
        meta(
          attributes: const {'property': 'og:image:alt'},
          content:
              '${steward.siteName}: Free, plain-language $ogScopeLabel legal steps, deadlines, and benefit bridges.',
        ),
        const meta(
          name: 'twitter:card',
          content: 'summary_large_image',
        ),
        if (jsonLd case final ld?)
          script(
            attributes: const {'type': 'application/ld+json'},
            content: encodeSafeJsonLd(ld),
          ),
        const link(rel: 'icon', href: '/favicon.svg', type: 'image/svg+xml'),
        const link(
          rel: 'icon',
          href: '/favicon.ico',
          attributes: {'sizes': '32x32'},
        ),
        script(src: assets.themeInitJsHref),
        link(rel: 'stylesheet', href: assets.cssHref),
        script(src: assets.jsHref, defer: true),
      ],
      body: Component.fragment([
        div(classes: 'cd-skip-links', [
          const a(href: '#main-content', classes: 'cd-skip', [
            Component.text('Skip to main content'),
          ]),
          if (safetySensitive)
            a(
              href: steward.quickExitUrl,
              classes: 'cd-skip',
              attributes: {
                'data-cd-exit': 'true',
                'rel': 'nofollow noreferrer',
              },
              [const Component.text('Exit this page')],
            ),
        ]),
        div(classes: 'cd-shell', [
          header(classes: 'cd-header', [
            a(href: '/', classes: 'cd-brand', [
              const span(
                classes: 'cd-brand-mark',
                attributes: {'aria-hidden': 'true'},
                [IconSvg('check', small: true)],
              ),
              span([Component.text(steward.siteName)]),
            ]),
            div(classes: 'cd-header-end', [
              nav(
                classes: 'cd-nav',
                attributes: {'aria-label': 'Primary'},
                [
                  for (final (key, href, label) in navItems)
                    a(
                      href: href,
                      attributes: activeNav == key
                          ? const {'aria-current': 'page'}
                          : null,
                      [Component.text(label)],
                    ),
                ],
              ),
              ThemeSwitcher(jurisdiction: jurisdiction),
            ]),
          ]),
          if (safetySensitive)
            aside(
              classes: 'cd-exit-bar',
              attributes: {'aria-label': 'Quick exit'},
              [
                const p(classes: 'cd-exit-hint', [
                  Component.text('Need to leave fast? Press '),
                  strong([Component.text('Shift')]),
                  Component.text(' three times or use this button.'),
                ]),
                a(
                  href: steward.quickExitUrl,
                  classes: 'cd-exit-btn',
                  attributes: {
                    'data-cd-exit': 'true',
                    'rel': 'nofollow noreferrer',
                  },
                  const [
                    IconSvg('shield', small: true),
                    span([Component.text('Exit this page')]),
                  ],
                ),
              ],
            ),
          main_(
            id: 'main-content',
            attributes: {
              'data-cd-surface': surface,
              'data-packet-module': ?assets.vaultPacketJsHref,
            },
            children,
          ),
          footer(classes: 'cd-footer', [
            const p([
              Component.text(
                'Independent public-interest rules. Not a government agency or legal advice. Zero cookies or tracking.',
              ),
            ]),
            if (assets.buildStamp case final stamp?)
              p(classes: 'cd-build-stamp', [Component.text('Build: $stamp')]),
            div(classes: 'cd-footer-links', [
              if (routePath != '/' && routePath != stateRoutes.topicsHref)
                a(href: stateRoutes.helpersHref, const [
                  Component.text('Helping someone?'),
                ]),
              const a(href: '/v1/index.json', [Component.text('JSON API')]),
              const a(href: '/llms.txt', [
                Component.text('AI rules (llms.txt)'),
              ]),
              if (routePath != '/about/') ...[
                a(href: footerEmailUrl, [Component.text(footerEmailLabel)]),
                a(href: footerMismatchUrl, [
                  Component.text(footerMismatchLabel),
                ]),
              ],
            ]),
          ]),
        ]),
      ]),
    );
  }
}
