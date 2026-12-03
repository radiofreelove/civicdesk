import 'package:civicdesk_core/civicdesk_core.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/civic_theme.dart';
import '../theme/theme_controller.dart';
import 'civic_icon.dart';
import 'theme_switcher_sheet.dart';

const double _wideNavBreakpoint = 720.0;

class _NavTarget {
  const _NavTarget({
    required this.label,
    required this.iconName,
    required this.route,
  });

  final String label;
  final String iconName;
  final String route;
}

const List<_NavTarget> _navTargets = [
  _NavTarget(label: 'Topics', iconName: 'home', route: '/'),
  _NavTarget(label: 'Bridges', iconName: 'spark', route: '/bridges'),
  _NavTarget(label: 'Open rules', iconName: 'book', route: '/open'),
  _NavTarget(label: 'Helpers', iconName: 'users', route: '/helpers'),
  _NavTarget(label: 'About', iconName: 'help', route: '/about'),
];

/// Adaptive CivicDesk application shell:
/// - Responsive wrapping top bar (never overflows at 320dp + 200%–400% text scale)
/// - Compact/scaled screens (< 400dp or >= 1.5x text scale): zero-2D-scroll
///   bottom bar with primary Topics link + Menu sheet for all destinations
/// - Medium screens (400..719dp): Material 3 [NavigationBar]
/// - Expanded screens (>= 720dp): vertically scrollable [NavigationRail]
/// - Explicit [FocusTraversalGroup] ordering so keyboard focus stays predictable
/// - Zero Quick Exit on neutral chrome (Quick Exit renders strictly inside
///   `safety_sensitive: true` workflow screens).
class CivicShell extends StatelessWidget {
  const CivicShell({
    required this.location,
    required this.themeController,
    required this.child,
    super.key,
  });

  final String location;
  final CivicThemeController themeController;
  final Widget child;

  int get _selectedIndex {
    if (location.startsWith('/bridges')) return 1;
    if (location.startsWith('/open')) return 2;
    if (location.startsWith('/helpers')) return 3;
    if (location.startsWith('/about')) return 4;
    return 0;
  }

  Future<void> _openNavMenu(BuildContext context, int selectedIdx) {
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) {
        final palette = CivicPaletteExtension.of(sheetContext);
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            child: Column(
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
                        'Navigation',
                        style: Theme.of(sheetContext).textTheme.titleLarge,
                      ),
                    ),
                    OutlinedButton(
                      onPressed: () => Navigator.of(sheetContext).pop(),
                      child: const Text('Close'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                for (var i = 0; i < _navTargets.length; i++) ...[
                  MergeSemantics(
                    child: Semantics(
                      selected: i == selectedIdx,
                      child: OutlinedButton(
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          context.go(_navTargets[i].route);
                        },
                        style:
                            OutlinedButton.styleFrom(
                              minimumSize: const Size(48, 52),
                              alignment: Alignment.centerLeft,
                              backgroundColor: i == selectedIdx
                                  ? palette.accentSoft
                                  : palette.bgSurface,
                              foregroundColor: i == selectedIdx
                                  ? palette.ruleInk
                                  : palette.inkPrimary,
                            ).copyWith(
                              side: WidgetStateProperty.resolveWith((states) {
                                if (states.contains(WidgetState.focused)) {
                                  return BorderSide(
                                    color: palette.focusRing,
                                    width: 2.5,
                                  );
                                }
                                return BorderSide(
                                  color: i == selectedIdx
                                      ? palette.selectedBorder
                                      : palette.interactiveBorder,
                                  width: i == selectedIdx
                                      ? 2.0
                                      : palette.interactiveBorderWidth,
                                );
                              }),
                            ),
                        child: Row(
                          children: [
                            CivicIcon(
                              _navTargets[i].iconName,
                              size: 20,
                              color: i == selectedIdx
                                  ? palette.ruleInk
                                  : palette.inkPrimary,
                            ),
                            const SizedBox(width: 12),
                            Expanded(child: Text(_navTargets[i].label)),
                            if (i == selectedIdx)
                              CivicIcon(
                                'check',
                                size: 18,
                                color: palette.ruleInk,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (i < _navTargets.length - 1) const SizedBox(height: 8),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = CivicPaletteExtension.of(context);
    final selectedIdx = _selectedIndex;
    final textScale = MediaQuery.textScalerOf(context).scale(14.0) / 14.0;
    final selectedIconColor = palette.isHighContrast
        ? palette.accentOnPrimary
        : palette.ruleInk;

    return LayoutBuilder(
      builder: (context, constraints) {
        final useRail = constraints.maxWidth >= _wideNavBreakpoint;
        final useCompactMenuBar =
            !useRail && (constraints.maxWidth < 400 || textScale >= 1.5);

        return Scaffold(
          body: FocusTraversalGroup(
            policy: OrderedTraversalPolicy(),
            child: Column(
              children: [
                FocusTraversalOrder(
                  order: const NumericFocusOrder(1),
                  child: Material(
                    color: palette.bgSurface,
                    shape: Border(
                      top: BorderSide(
                        color: palette.accentPrimary,
                        width: CivicDesignTokens.topRuleWidth,
                      ),
                      bottom: BorderSide(color: palette.borderSubtle),
                    ),
                    child: SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        child: SizedBox(
                          width: double.infinity,
                          child: Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 10,
                            runSpacing: 8,
                            children: [
                              _BrandHomeButton(onTap: () => context.go('/')),
                              ThemeSwitcherButton(controller: themeController),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Row(
                    children: [
                      if (useRail) ...[
                        FocusTraversalOrder(
                          order: const NumericFocusOrder(3),
                          child: LayoutBuilder(
                            builder: (context, railConstraints) {
                              return SingleChildScrollView(
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                    minHeight: railConstraints.maxHeight,
                                  ),
                                  child: IntrinsicHeight(
                                    child: NavigationRail(
                                      selectedIndex: selectedIdx,
                                      labelType: NavigationRailLabelType.all,
                                      onDestinationSelected: (idx) =>
                                          context.go(_navTargets[idx].route),
                                      destinations: [
                                        for (
                                          var i = 0;
                                          i < _navTargets.length;
                                          i++
                                        )
                                          NavigationRailDestination(
                                            icon: CivicIcon(
                                              _navTargets[i].iconName,
                                              size: 20,
                                              color: palette.inkPrimary,
                                            ),
                                            selectedIcon: CivicIcon(
                                              _navTargets[i].iconName,
                                              size: 20,
                                              color: selectedIconColor,
                                            ),
                                            label: Text(_navTargets[i].label),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        const VerticalDivider(width: 1),
                      ],
                      Expanded(
                        child: FocusTraversalOrder(
                          order: const NumericFocusOrder(2),
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 800),
                              child: child,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: useRail
              ? null
              : useCompactMenuBar
              ? Material(
                  color: palette.bgSurface,
                  shape: Border(top: BorderSide(color: palette.borderSubtle)),
                  child: SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          MergeSemantics(
                            child: Semantics(
                              selected: selectedIdx == 0,
                              child: OutlinedButton(
                                onPressed: () => context.go('/'),
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(48, 48),
                                  backgroundColor: selectedIdx == 0
                                      ? palette.accentSoft
                                      : palette.bgSurface,
                                  foregroundColor: selectedIdx == 0
                                      ? palette.ruleInk
                                      : palette.inkPrimary,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      CivicDesignTokens.radiusMd,
                                    ),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    CivicIcon(
                                      'home',
                                      size: 18,
                                      color: selectedIdx == 0
                                          ? palette.ruleInk
                                          : palette.inkPrimary,
                                    ),
                                    const SizedBox(width: 6),
                                    const Flexible(child: Text('Topics')),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          OutlinedButton(
                            key: const Key('compact-nav-menu-btn'),
                            onPressed: () => _openNavMenu(context, selectedIdx),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(48, 48),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  CivicDesignTokens.radiusMd,
                                ),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CivicIcon(
                                  'book',
                                  size: 18,
                                  color: palette.inkPrimary,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    'Menu (${_navTargets[selectedIdx].label})',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              : NavigationBar(
                  selectedIndex: selectedIdx,
                  onDestinationSelected: (idx) =>
                      context.go(_navTargets[idx].route),
                  destinations: [
                    for (final target in _navTargets)
                      NavigationDestination(
                        icon: CivicIcon(
                          target.iconName,
                          size: 20,
                          color: palette.inkPrimary,
                        ),
                        selectedIcon: CivicIcon(
                          target.iconName,
                          size: 20,
                          color: selectedIconColor,
                        ),
                        label: target.label,
                      ),
                  ],
                ),
        );
      },
    );
  }
}

/// Interactive Home brand button that preserves `SemanticsAction.tap` and
/// keyboard focusability (never wrapping `InkWell` in `excludeSemantics: true`)
/// and draws an explicit `palette.focusRing` border when keyboard-focused.
class _BrandHomeButton extends StatefulWidget {
  const _BrandHomeButton({required this.onTap});

  final VoidCallback onTap;

  @override
  State<_BrandHomeButton> createState() => _BrandHomeButtonState();
}

class _BrandHomeButtonState extends State<_BrandHomeButton> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final palette = CivicPaletteExtension.of(context);
    final siteName = JurisdictionRegistry.steward.siteName;

    return Semantics(
      container: true,
      button: true,
      label: '$siteName home',
      child: Material(
        color: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(CivicDesignTokens.radiusMd),
          side: _focused
              ? BorderSide(color: palette.focusRing, width: 2.5)
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: const Key('brand-home-btn'),
          onFocusChange: (hasFocus) => setState(() => _focused = hasFocus),
          onTap: widget.onTap,
          child: ExcludeSemantics(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: palette.accentPrimary,
                        borderRadius: BorderRadius.circular(
                          CivicDesignTokens.radiusSm,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: CivicIcon(
                          'check',
                          size: 17,
                          color: palette.accentOnPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 9),
                    Flexible(
                      child: Text(
                        siteName,
                        style: TextStyle(
                          fontSize: 21,
                          letterSpacing: -0.4,
                          fontWeight: FontWeight.w700,
                          color: palette.inkPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
