import 'package:civicdesk_core/civicdesk_core.dart';
import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import 'icon_svg.dart';

/// Authority indicator encoded with plain-language typography, an inline icon
/// for court/discretion emphasis, and CSS forced-colors border encoding.
class AuthorityPill extends StatelessComponent {
  const AuthorityPill(this.mode, {this.compact = false, super.key});

  final DecisionMode mode;
  final bool compact;

  @override
  Component build(BuildContext context) {
    final sizeClass = compact ? ' cd-auth-inline-sm' : '';
    final showIcon =
        mode == DecisionMode.inCourt || mode == DecisionMode.judgmentBound;
    return span(classes: 'cd-auth-inline cd-auth-${mode.wireValue}$sizeClass', [
      if (showIcon) IconSvg(mode.iconName, small: true),
      span([Component.text(mode.label)]),
    ]);
  }
}

/// Header authority summary for an Action Pass: shows the shared mode +
/// plain-language summary when all steps agree, or canonical mixed rule labels
/// when steps combine multiple decision modes.
class PassHeaderAuthority extends StatelessComponent {
  const PassHeaderAuthority({
    required this.modes,
    required this.primary,
    super.key,
  });

  final List<DecisionMode> modes;
  final DecisionMode primary;

  @override
  Component build(BuildContext context) {
    final uniqueModes = modes.toSet();
    if (uniqueModes.length <= 1) {
      return div(classes: 'cd-auth-head', [
        AuthorityPill(primary),
        span(classes: 'cd-auth-sub', [Component.text(primary.shortMeaning)]),
      ]);
    }
    return div(classes: 'cd-auth-head', [
      const span(classes: 'cd-auth-inline cd-auth-mixed', [
        span([Component.text(DecisionMode.mixedHeaderLabel)]),
      ]),
      span(classes: 'cd-auth-sub', [
        Component.text(DecisionMode.mixedSublineFor(uniqueModes)),
      ]),
    ]);
  }
}
