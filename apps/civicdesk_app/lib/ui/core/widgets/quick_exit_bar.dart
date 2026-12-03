import 'package:civicdesk_core/civicdesk_core.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/civic_theme.dart';
import 'civic_icon.dart';

/// Calm, high-contrast Quick Exit bar scoped STRICTLY to workflows with
/// `safetySensitive == true` (`/or/lease-options`, `/or/id-records`).
///
/// Mirrors CivicDesk Web's safety guarantees:
/// - Calm `"Exit this page"` button (`>=48x48dp` target, paired icon + label)
/// - Non-repeat triple-`Shift` keyboard shortcut within 1.5s
/// - Invokes [onQuickExit] to wipe in-RAM route/session state and launch
///   `https://www.weather.gov` externally.
class QuickExitBar extends StatefulWidget {
  const QuickExitBar({required this.onQuickExit, super.key});

  final VoidCallback onQuickExit;

  @override
  State<QuickExitBar> createState() => _QuickExitBarState();
}

class _QuickExitBarState extends State<QuickExitBar> {
  final List<DateTime> _shiftTaps = [];

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_handleKeyEvent);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_handleKeyEvent);
    super.dispose();
  }

  bool _handleKeyEvent(KeyEvent event) {
    if (event is! KeyDownEvent) return false;
    final key = event.logicalKey;
    final isShift =
        key == LogicalKeyboardKey.shiftLeft ||
        key == LogicalKeyboardKey.shiftRight ||
        key == LogicalKeyboardKey.shift;
    if (!isShift) {
      _shiftTaps.clear();
      return false;
    }
    final now = DateTime.now();
    _shiftTaps.removeWhere((t) => now.difference(t).inMilliseconds >= 1500);
    _shiftTaps.add(now);
    if (_shiftTaps.length >= 3) {
      _shiftTaps.clear();
      widget.onQuickExit();
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final palette = CivicPaletteExtension.of(context);
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: 'Quick Exit control',
      child: DecoratedBox(
        key: const Key('quick-exit-bar'),
        decoration: BoxDecoration(
          color: palette.bgSurface,
          borderRadius: BorderRadius.circular(CivicDesignTokens.radiusMd),
          border: Border.all(color: palette.borderStrong, width: 2),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 10,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Text(
                  'Need to leave fast? Tap Exit this page or press Shift 3 times.',
                  style: TextStyle(fontSize: 14, color: palette.inkSecondary),
                ),
              ),
              FilledButton.icon(
                key: const Key('quick-exit-button'),
                onPressed: widget.onQuickExit,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  backgroundColor: palette.inkPrimary,
                  foregroundColor: palette.bgSurface,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                ),
                icon: CivicIcon('external', size: 18, color: palette.bgSurface),
                label: Text(
                  'Exit this page',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: palette.bgSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Default helper URL for Quick Exit ([JurisdictionRegistry.steward.quickExitUrl]).
final Uri defaultQuickExitUri = Uri.parse(
  JurisdictionRegistry.steward.quickExitUrl,
);
