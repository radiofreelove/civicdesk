import 'package:civicdesk_core/civicdesk_core.dart';
import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../components/civic_layout.dart';
import '../components/icon_svg.dart';
import '../components/web_helpers.dart';

/// Multi-state Layer 0 front door (`/`, < 35 visible words) routing residents
/// directly to `/or/`, `/wa/`, or `/ut/`.
class StateFrontDoorPage extends StatelessComponent {
  const StateFrontDoorPage({
    required this.states,
    required this.assets,
    this.steward = JurisdictionRegistry.steward,
    super.key,
  });

  final List<JurisdictionConfig> states;
  final AssetPaths assets;
  final SiteStewardConfig steward;

  @override
  Component build(BuildContext context) {
    final names = states.map((st) => st.name).join(', ');
    final description =
        '$names benefits, housing court, family court, safety options, and ID updates. See deadlines, required proof, and printable slips. Free. Nothing you enter is saved.';
    final baseOrigin = steward.siteOrigin.replaceFirst(RegExp(r'/+$'), '');
    final defaultRoutes = states.isNotEmpty
        ? StateRoutePaths.forPrefix(states.first.slugPrefix)
        : StateRoutePaths.singleStateRoot;

    return CivicLayout(
      title: 'Clear next steps for state rules',
      description: description,
      safetySensitive: false,
      surface: 'front-door',
      routePath: '/',
      canonicalPath: '/',
      assets: assets,
      states: states,
      stateRoutes: defaultRoutes,
      steward: steward,
      jsonLd: {
        '@context': 'https://schema.org',
        '@type': 'WebSite',
        'name': steward.siteName,
        'url': '$baseOrigin/',
        'description': description,
        'isAccessibleForFree': true,
        'license': 'https://creativecommons.org/licenses/by/4.0/',
      },
      children: [
        const h1([Component.text('Pick your state.')]),
        const p(classes: 'cd-lead', [
          Component.text('Free legal steps and deadlines. Nothing saved.'),
        ]),
        div(classes: 'cd-tile-grid', [
          for (final st in states)
            a(href: '/${st.slugPrefix}/', classes: 'cd-tile', [
              const span(classes: 'cd-tile-icon', [IconSvg('pin')]),
              span(classes: 'cd-tile-body', [
                span(classes: 'cd-tile-title', [Component.text(st.name)]),
                const span(classes: 'cd-tile-cue', [
                  Component.text('Benefits, housing, family, safety, ID'),
                ]),
              ]),
              const span(classes: 'cd-tile-arrow', [
                IconSvg('arrow_right', small: true),
              ]),
            ]),
        ]),
      ],
    );
  }
}
