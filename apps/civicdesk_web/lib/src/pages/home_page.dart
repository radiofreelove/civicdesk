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
    this.jurisdiction = JurisdictionRegistry.defaultJurisdiction,
    super.key,
  });

  final List<RuleWorkflow> workflows;
  final AssetPaths assets;
  final JurisdictionConfig jurisdiction;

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

    return CivicLayout(
      title: 'Clear next steps for ${jurisdiction.name} rules',
      description:
          '${jurisdiction.name} benefits, housing court, family court, safety options, and ID updates. See deadlines, required proof, and printable slips. Free. Nothing you enter is saved.',
      safetySensitive: false,
      surface: 'front-door',
      routePath: '/',
      assets: assets,
      jurisdiction: jurisdiction,
      children: [
        const h1([Component.text('Get clear next steps.')]),
        p(classes: 'cd-lead', [
          const Component.text('Pick a topic. Nothing saved.'),
          const RawText(' &middot; '),
          Component.text('${jurisdiction.name} laws checked $checkedMonth'),
        ]),
        const p(classes: 'cd-chain-note', [
          Component.text('One benefit letter unlocks '),
          a(href: '/bridges/', [Component.text('bridges')]),
          Component.text(': skip checks, request fee waivers.'),
        ]),
        TopicTileGrid(
          workflows: workflows,
          bridgesCue: 'Skip repeat checks, fees',
          includeBridgesTile: false,
        ),
        const div(classes: 'cd-helper-callout', [
          span([Component.text('Helping someone?')]),
          a(href: '/helpers/', [
            IconSvg('users', small: true),
            span([Component.text('Helper guide & flyer')]),
          ]),
        ]),
      ],
    );
  }
}
