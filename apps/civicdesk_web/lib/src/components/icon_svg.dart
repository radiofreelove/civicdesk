import 'package:civicdesk_core/civicdesk_core.dart';
import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

/// Renders one of CivicDesk's uniform 24x24, 2px-stroke `currentColor` inline
/// SVG icons (`aria-hidden="true"`). Always paired with visible text labels.
class IconSvg extends StatelessComponent {
  const IconSvg(this.name, {this.small = false, this.extraClasses, super.key});

  final String name;
  final bool small;
  final String? extraClasses;

  @override
  Component build(BuildContext context) {
    final baseClass = small ? 'cd-icon-sm' : 'cd-icon';
    final cls = extraClasses == null ? baseClass : '$baseClass $extraClasses';
    return RawText(CivicIcons.renderSvg(name, className: cls));
  }
}

/// Renders a `<summary>` with leading icon, visible label, and animated chevron.
class DetailsSummary extends StatelessComponent {
  const DetailsSummary({
    required this.iconName,
    required this.label,
    super.key,
  });

  final String iconName;
  final String label;

  @override
  Component build(BuildContext context) {
    return summary([
      span(classes: 'cd-summary-label', [
        IconSvg(iconName, small: true),
        span([Component.text(label)]),
      ]),
      const IconSvg('chevron_down', small: true, extraClasses: 'cd-chevron'),
    ]);
  }
}
