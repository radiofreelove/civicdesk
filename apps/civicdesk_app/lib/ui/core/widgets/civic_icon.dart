import 'package:civicdesk_core/civicdesk_core.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

/// Renders an inline `24×24`, `2px`-stroke icon from [CivicIcons] in
/// `packages/civicdesk_core`.
///
/// Decorative by default (`excludeFromSemantics: true`) because CivicDesk
/// strictly requires every icon to be paired with a visible 2–4 word text label.
class CivicIcon extends StatelessWidget {
  const CivicIcon(this.name, {this.size = 20, this.color, super.key});

  final String name;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final effectiveColor = color ?? IconTheme.of(context).color ?? Colors.black;
    final inner = CivicIcons.paths[name];
    if (inner == null) {
      throw ArgumentError('Unknown CivicIcons key "$name"');
    }
    final svg =
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" '
        'fill="none" stroke="#000000" stroke-width="2" '
        'stroke-linecap="round" stroke-linejoin="round">$inner</svg>';
    return SvgPicture.string(
      svg,
      width: size,
      height: size,
      excludeFromSemantics: true,
      colorFilter: ColorFilter.mode(effectiveColor, BlendMode.srcIn),
    );
  }
}
