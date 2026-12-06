import 'package:civicdesk_core/civicdesk_core.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/civic_theme.dart';
import '../theme/theme_controller.dart';
import 'civic_icon.dart';

/// Accessible header trigger (paired icon + visible 2–4 word text label,
/// >=48x48dp touch target) opening a RAM-only theme selection bottom sheet.
class ThemeSwitcherButton extends StatelessWidget {
  const ThemeSwitcherButton({required this.controller, super.key});

  final CivicThemeController controller;

  @override
  Widget build(BuildContext context) {
    final palette = CivicPaletteExtension.of(context);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return OutlinedButton(
          key: const Key('theme-switcher-trigger'),
          onPressed: () => _openSheet(context),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(48, 48),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(CivicDesignTokens.radiusMd),
            ),
            backgroundColor: palette.bgSurface,
            foregroundColor: palette.inkPrimary,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CivicIcon(
                controller.iconName,
                size: 18,
                color: palette.inkPrimary,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  controller.buttonLabel,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: palette.inkPrimary,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _openSheet(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            child: _ThemeOptionsSheet(controller: controller),
          ),
        );
      },
    );
  }
}

class _ThemeOptionsSheet extends StatelessWidget {
  const _ThemeOptionsSheet({required this.controller});

  final CivicThemeController controller;

  @override
  Widget build(BuildContext context) {
    final palette = CivicPaletteExtension.of(context);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final active = controller.preference;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 6,
              children: [
                Semantics(
                  header: true,
                  headingLevel: 2,
                  child: Text(
                    'Display theme',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                OutlinedButton(
                  key: const Key('theme-sheet-close-btn'),
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Close'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Semantics(
              container: true,
              liveRegion: true,
              child: Text(
                controller.statusDescription,
                key: const Key('theme-status-text'),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            const SizedBox(height: 14),
            _ThemeOptionRow(
              preference: ThemePreference.system,
              iconName: 'monitor',
              title: 'System default',
              subtitle: 'Matches your device light or dark mode.',
              selected: active == ThemePreference.system,
              palette: palette,
              onSelect: () {
                controller.setPreference(ThemePreference.system);
                Navigator.of(context).pop();
              },
            ),
            const SizedBox(height: 8),
            _ThemeOptionRow(
              preference: ThemePreference.solarAuto,
              iconName: 'sunset',
              title: 'Solar Auto',
              subtitle: 'Offline sunrise/sunset from time zone (no GPS).',
              selected: active == ThemePreference.solarAuto,
              palette: palette,
              onSelect: () {
                controller.setPreference(ThemePreference.solarAuto);
                Navigator.of(context).pop();
              },
            ),
            const SizedBox(height: 8),
            _ThemeOptionRow(
              preference: ThemePreference.light,
              iconName: 'sun',
              title: 'Light mode',
              subtitle: 'High-contrast light background for bright light.',
              selected: active == ThemePreference.light,
              palette: palette,
              onSelect: () {
                controller.setPreference(ThemePreference.light);
                Navigator.of(context).pop();
              },
            ),
            const SizedBox(height: 8),
            _ThemeOptionRow(
              preference: ThemePreference.dark,
              iconName: 'moon',
              title: 'Dark mode',
              subtitle: 'Low-glare dark background for dim rooms.',
              selected: active == ThemePreference.dark,
              palette: palette,
              onSelect: () {
                controller.setPreference(ThemePreference.dark);
                Navigator.of(context).pop();
              },
            ),
          ],
        );
      },
    );
  }
}

class _ThemeOptionRow extends StatefulWidget {
  const _ThemeOptionRow({
    required this.preference,
    required this.iconName,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.palette,
    required this.onSelect,
  });

  final ThemePreference preference;
  final String iconName;
  final String title;
  final String subtitle;
  final bool selected;
  final CivicPaletteExtension palette;
  final VoidCallback onSelect;

  @override
  State<_ThemeOptionRow> createState() => _ThemeOptionRowState();
}

class _ThemeOptionRowState extends State<_ThemeOptionRow> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    final selected = widget.selected;
    final bg = selected ? palette.accentSoft : palette.bgSurface;
    final fg = selected ? palette.ruleInk : palette.inkPrimary;
    final subColor = selected ? palette.ruleInk : palette.inkSecondary;
    final borderColor = _focused
        ? palette.focusRing
        : selected
        ? palette.selectedBorder
        : palette.interactiveBorder;
    final borderWidth = _focused
        ? 2.5
        : selected
        ? 2.0
        : palette.interactiveBorderWidth;

    return Semantics(
      container: true,
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: Material(
        color: bg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(CivicDesignTokens.radiusMd),
          side: BorderSide(color: borderColor, width: borderWidth),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: Key('theme-option-${widget.preference.wireValue}'),
          onFocusChange: (hasFocus) => setState(() => _focused = hasFocus),
          onTap: widget.onSelect,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  CivicIcon(widget.iconName, size: 22, color: fg),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.title,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: fg,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.subtitle,
                          style: TextStyle(fontSize: 13, color: subColor),
                        ),
                      ],
                    ),
                  ),
                  if (selected) CivicIcon('check', size: 20, color: fg),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
