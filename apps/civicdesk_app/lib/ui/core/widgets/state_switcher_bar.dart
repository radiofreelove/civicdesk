import 'package:civicdesk_core/civicdesk_core.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/civic_theme.dart';
import 'civic_icon.dart';

/// Shared RAM-only state selector pill bar used on Topics, Bridges, and Helpers.
class StateSwitcherBar extends StatelessWidget {
  const StateSwitcherBar({
    required this.activeStates,
    required this.selectedCode,
    required this.onSelectJurisdiction,
    super.key,
  });

  final List<JurisdictionConfig> activeStates;
  final String selectedCode;
  final ValueChanged<JurisdictionConfig>? onSelectJurisdiction;

  @override
  Widget build(BuildContext context) {
    final onSelect = onSelectJurisdiction;
    if (activeStates.length <= 1 || onSelect == null) {
      return const SizedBox.shrink();
    }
    return Semantics(
      container: true,
      label: 'Select state',
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final stateConfig in activeStates)
            _StateSelectorPill(
              key: Key('state-chip-${stateConfig.slugPrefix}'),
              stateConfig: stateConfig,
              selected: stateConfig.code == selectedCode,
              onTap: () => onSelect(stateConfig),
            ),
        ],
      ),
    );
  }
}

class _StateSelectorPill extends StatelessWidget {
  const _StateSelectorPill({
    required this.stateConfig,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final JurisdictionConfig stateConfig;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = CivicPaletteExtension.of(context);
    final selectedFg = palette.isHighContrast
        ? palette.inkPrimary
        : palette.ruleInk;

    return MergeSemantics(
      child: Semantics(
        selected: selected,
        child: OutlinedButton(
          onPressed: onTap,
          style:
              OutlinedButton.styleFrom(
                minimumSize: const Size(88, 48),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                backgroundColor: selected
                    ? palette.accentSoft
                    : palette.bgSurface,
                foregroundColor: selected ? selectedFg : palette.inkPrimary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(
                    CivicDesignTokens.radiusMd,
                  ),
                ),
              ).copyWith(
                side: WidgetStateProperty.resolveWith((states) {
                  if (states.contains(WidgetState.focused)) {
                    return BorderSide(color: palette.focusRing, width: 2.5);
                  }
                  return BorderSide(
                    color: selected
                        ? palette.selectedBorder
                        : palette.interactiveBorder,
                    width: selected ? 2.0 : palette.interactiveBorderWidth,
                  );
                }),
              ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CivicIcon(
                selected ? 'check' : 'pin',
                size: 17,
                color: selected ? selectedFg : palette.accentPrimary,
              ),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  stateConfig.name,
                  style: TextStyle(
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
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
