import 'package:civicdesk_core/civicdesk_core.dart';
import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import 'icon_svg.dart';

/// Triple-encoded authority badge (color + distinct solid/dashed/double/dotted
/// border + icon + plain-language label) surviving colorblindness, forced-colors,
/// and monochrome printing.
class AuthorityPill extends StatelessComponent {
  const AuthorityPill(this.mode, {this.compact = false, super.key});

  final DecisionMode mode;
  final bool compact;

  @override
  Component build(BuildContext context) {
    final sizeClass = compact ? ' cd-auth-pill-sm' : '';
    return span(classes: 'cd-auth-pill cd-auth-${mode.wireValue}$sizeClass', [
      IconSvg(mode.iconName, small: true),
      span([Component.text(mode.label)]),
    ]);
  }
}

/// Header authority badge for an Action Pass: shows the single mode when all
/// steps agree, or a neutral "Varies by step" badge when steps mix modes.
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
    if (modes.length <= 1) {
      return AuthorityPill(primary);
    }
    return const span(classes: 'cd-auth-pill cd-auth-mixed', [
      IconSvg('scale', small: true),
      span([Component.text('Varies by step')]),
    ]);
  }
}
