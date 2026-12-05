import 'package:civicdesk_core/civicdesk_core.dart';
import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import 'icon_svg.dart';

/// Shared topic tile grid rendered on both the Home front door (`/`) and the
/// 404 recovery page (`/404.html`), eliminating duplicate markup.
class TopicTileGrid extends StatelessComponent {
  const TopicTileGrid({
    required this.workflows,
    required this.bridgesCue,
    this.bridgesHref = '/bridges/',
    this.includeBridgesTile = true,
    super.key,
  });

  final List<RuleWorkflow> workflows;
  final String bridgesCue;
  final String bridgesHref;
  final bool includeBridgesTile;

  @override
  Component build(BuildContext context) {
    final concrete = workflows.where((w) => !w.isAbstract).toList()
      ..sort(
        (left, right) =>
            (left.homeOrder ?? 99).compareTo(right.homeOrder ?? 99),
      );

    return div(classes: 'cd-tile-grid', [
      for (final w in concrete)
        a(href: '/${w.slug}/', classes: 'cd-tile', [
          span(classes: 'cd-tile-icon', [IconSvg(w.icon.wireValue)]),
          span(classes: 'cd-tile-body', [
            span(classes: 'cd-tile-title', [Component.text(w.shortTitle)]),
            span(classes: 'cd-tile-cue', [
              Component.text(w.homeCue ?? w.jurisdictionLabel),
            ]),
          ]),
          const span(classes: 'cd-tile-arrow', [
            IconSvg('arrow_right', small: true),
          ]),
        ]),
      if (includeBridgesTile)
        a(href: bridgesHref, classes: 'cd-tile', [
          const span(classes: 'cd-tile-icon', [IconSvg('key')]),
          span(classes: 'cd-tile-body', [
            const span(classes: 'cd-tile-title', [
              Component.text('Reuse one benefit letter'),
            ]),
            span(classes: 'cd-tile-cue', [Component.text(bridgesCue)]),
          ]),
          const span(classes: 'cd-tile-arrow', [
            IconSvg('arrow_right', small: true),
          ]),
        ]),
    ]);
  }
}
