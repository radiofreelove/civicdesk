import 'package:civicdesk_core/civicdesk_core.dart';
import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../components/civic_layout.dart';
import '../components/icon_svg.dart';
import '../components/topic_tile_grid.dart';
import '../components/web_helpers.dart';

/// Friendly recovery 404 page (`/404.html`), reusing [TopicTileGrid].
class NotFoundPage extends StatelessComponent {
  const NotFoundPage({
    required this.workflows,
    required this.assets,
    this.jurisdiction = JurisdictionRegistry.defaultJurisdiction,
    this.states = const [],
    this.stateRoutes = StateRoutePaths.singleStateRoot,
    super.key,
  });

  final List<RuleWorkflow> workflows;
  final AssetPaths assets;
  final JurisdictionConfig jurisdiction;
  final List<JurisdictionConfig> states;
  final StateRoutePaths stateRoutes;

  @override
  Component build(BuildContext context) {
    return CivicLayout(
      title: 'Page Not Found',
      description:
          'Page not found. Pick a CivicDesk topic for benefits, housing court, family court, safety options, ID records, or benefit bridges.',
      safetySensitive: false,
      surface: 'reference',
      routePath: '/404.html',
      canonicalPath: null,
      assets: assets,
      jurisdiction: jurisdiction,
      states: states.isNotEmpty ? states : null,
      stateRoutes: stateRoutes,
      children: [
        const h1([Component.text('Page not found.')]),
        const p(classes: 'cd-lead', [
          Component.text('That link may have moved. Pick a topic below.'),
        ]),
        if (states.length > 1)
          div(classes: 'cd-tile-grid', [
            for (final state in states)
              a(href: '/${state.slugPrefix}/', classes: 'cd-tile', [
                const span(classes: 'cd-tile-icon', [IconSvg('book')]),
                span(classes: 'cd-tile-body', [
                  span(classes: 'cd-tile-title', [
                    Component.text(state.name),
                  ]),
                  const span(classes: 'cd-tile-cue', [
                    Component.text(
                      'Benefits, housing, family, safety, ID & bridges',
                    ),
                  ]),
                ]),
                const span(classes: 'cd-tile-arrow', [
                  IconSvg('arrow_right', small: true),
                ]),
              ]),
          ])
        else
          TopicTileGrid(
            workflows: workflows,
            bridgesHref: stateRoutes.bridgesHref,
            bridgesCue: 'Skip repeat checks and fees',
          ),
        const div(classes: 'cd-tools-row', [
          a(href: '/', classes: 'cd-btn cd-btn-secondary', [
            IconSvg('home', small: true),
            span([Component.text('Go to home page')]),
          ]),
        ]),
      ],
    );
  }
}
