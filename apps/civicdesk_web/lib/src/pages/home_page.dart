import 'package:civicdesk_core/civicdesk_core.dart';
import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../components/civic_layout.dart';
import '../components/icon_svg.dart';
import '../components/topic_tile_grid.dart';
import '../components/web_helpers.dart';

/// Layer 0 front door (`/`, <= 60 visible words).
class HomePage extends StatelessComponent {
  const HomePage({
    required this.workflows,
    required this.assets,
    this.routePath = '/',
    this.stateRoutes = StateRoutePaths.singleStateRoot,
    this.jurisdiction = JurisdictionRegistry.defaultJurisdiction,
    this.steward = JurisdictionRegistry.steward,
    super.key,
  });

  final List<RuleWorkflow> workflows;
  final AssetPaths assets;
  final String routePath;
  final StateRoutePaths stateRoutes;
  final JurisdictionConfig jurisdiction;
  final SiteStewardConfig steward;

  @override
  Component build(BuildContext context) {
    final retrievedDates = <String>[
      for (final w in workflows)
        if (!w.isAbstract)
          for (final c in w.criteria)
            if (c.sourceRetrieved.isNotEmpty) c.sourceRetrieved,
    ]..sort();
    final checkedMonth = retrievedDates.isNotEmpty
        ? formatMonthYear(retrievedDates.first)
        : 'Nov 2026';

    final description =
        '${jurisdiction.name} benefits, housing court, family court, safety options, and ID updates. See deadlines, required proof, and printable slips. Free. Nothing you enter is saved.';
    final baseOrigin = steward.siteOrigin.replaceFirst(RegExp(r'/+$'), '');

    return CivicLayout(
      title: 'Clear next steps for ${jurisdiction.name} rules',
      description: description,
      safetySensitive: false,
      surface: 'front-door',
      routePath: routePath,
      canonicalPath: routePath,
      assets: assets,
      jurisdiction: jurisdiction,
      stateRoutes: stateRoutes,
      steward: steward,
      jsonLd: routePath == '/'
          ? {
              '@context': 'https://schema.org',
              '@type': 'WebSite',
              'name': steward.siteName,
              'url': '$baseOrigin/',
              'description': description,
              'isAccessibleForFree': true,
              'license': 'https://creativecommons.org/licenses/by/4.0/',
            }
          : null,
      children: [
        const h1([Component.text('Get clear next steps.')]),
        p(classes: 'cd-lead', [
          const Component.text('Pick a topic. Nothing saved.'),
          const RawText(' &middot; '),
          Component.text('${jurisdiction.name} laws checked $checkedMonth'),
        ]),
        p(classes: 'cd-chain-note', [
          a(href: stateRoutes.bridgesHref, const [
            Component.text('Reuse one benefit letter'),
          ]),
          const Component.text(' to skip checks and fees.'),
        ]),
        TopicTileGrid(
          workflows: workflows,
          bridgesHref: stateRoutes.bridgesHref,
          bridgesCue: 'Skip repeat checks, fees',
          includeBridgesTile: false,
        ),
        div(classes: 'cd-helper-callout', [
          const span([Component.text('Helping someone?')]),
          a(href: stateRoutes.helpersHref, const [
            IconSvg('users', small: true),
            span([Component.text('Helper guide & flyer')]),
          ]),
        ]),
      ],
    );
  }
}
