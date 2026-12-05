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
    this.stateRoutes = StateRoutePaths.singleStateRoot,
    super.key,
  });

  final List<RuleWorkflow> workflows;
  final AssetPaths assets;
  final JurisdictionConfig jurisdiction;
  final StateRoutePaths stateRoutes;

  @override
  Component build(BuildContext context) {
    return CivicLayout(
      title: 'Page Not Found',
      description:
          'Page not found. Choose a ${jurisdiction.name} topic on CivicDesk for benefits, renters\' rights, ID records, lease options, or benefit-letter proof skips.',
      safetySensitive: false,
      surface: 'reference',
      routePath: '/404.html',
      canonicalPath: null,
      assets: assets,
      jurisdiction: jurisdiction,
      stateRoutes: stateRoutes,
      children: [
        const h1([Component.text('Page not found.')]),
        p(classes: 'cd-lead', [
          Component.text(
            'That link may have been shortened or moved. Pick an ${jurisdiction.name} topic below to get where you need to go.',
          ),
        ]),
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
