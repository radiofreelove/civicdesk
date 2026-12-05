import 'package:civicdesk_core/civicdesk_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/civic_theme.dart';
import '../../core/widgets/civic_icon.dart';

const double _twoColumnBreakpoint = 544.0;

/// Layer 0 Front Door screen (1 decision per screen, visual-first tiles,
/// adaptive 1-col / 2-col layout via [LayoutBuilder], zero Quick Exit).
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    required this.bundle,
    required this.onSelectWorkflow,
    required this.onOpenBridges,
    required this.onOpenHelpers,
    this.jurisdiction = JurisdictionRegistry.defaultJurisdiction,
    this.onSelectJurisdiction,
    super.key,
  });

  final CivicRegistryBundle bundle;
  final ValueChanged<RuleWorkflow> onSelectWorkflow;
  final VoidCallback onOpenBridges;
  final VoidCallback onOpenHelpers;
  final JurisdictionConfig jurisdiction;
  final ValueChanged<JurisdictionConfig>? onSelectJurisdiction;

  @override
  Widget build(BuildContext context) {
    final palette = CivicPaletteExtension.of(context);
    final activeStates = bundle.activeJurisdictions;
    final scopedWorkflows = bundle.workflowsForJurisdiction(jurisdiction.code);
    final workflows = scopedWorkflows.isNotEmpty
        ? scopedWorkflows
        : bundle.workflows;
    final bridgeCount = bundle.bridgesForJurisdiction(jurisdiction.code).length;
    final effectiveJurisdiction = scopedWorkflows.isNotEmpty
        ? jurisdiction
        : JurisdictionRegistry.resolve(
            workflows.isNotEmpty ? workflows.first.jurisdiction : null,
          );
    final retrievedDates = <String>[
      for (final w in workflows)
        for (final c in w.criteria)
          if (c.sourceRetrieved.isNotEmpty) c.sourceRetrieved,
    ]..sort();
    final checkedMonth = retrievedDates.isNotEmpty
        ? formatMonthYear(retrievedDates.first)
        : 'Nov 2026';

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
      children: [
        Semantics(
          header: true,
          headingLevel: 1,
          child: Text(
            'Get clear next steps.',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Pick a topic. Nothing saved. · ${effectiveJurisdiction.name} laws checked $checkedMonth',
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: palette.inkSecondary),
        ),
        const SizedBox(height: 6),
        Text(
          'One benefit letter unlocks bridges: skip checks, request fee waivers.',
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: palette.inkSecondary),
        ),
        if (activeStates.length > 1 && onSelectJurisdiction != null) ...[
          const SizedBox(height: 14),
          Semantics(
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
                    selected: stateConfig.code == effectiveJurisdiction.code,
                    onTap: () => onSelectJurisdiction!(stateConfig),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 20),
        LayoutBuilder(
          builder: (context, constraints) {
            final textScale =
                MediaQuery.textScalerOf(context).scale(14.0) / 14.0;
            final twoCol =
                constraints.maxWidth >= _twoColumnBreakpoint && textScale < 1.5;
            if (!twoCol) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final wf in workflows) ...[
                    _TopicTile(
                      key: Key('topic-tile-${wf.workflowId}'),
                      iconName: wf.icon.wireValue,
                      title: wf.shortTitle,
                      cue: wf.homeCue ?? wf.summaryLine,
                      onTap: () => onSelectWorkflow(wf),
                    ),
                    const SizedBox(height: 10),
                  ],
                  _TopicTile(
                    key: const Key('topic-tile-bridges'),
                    iconName: 'spark',
                    title: 'Reuse one benefit letter',
                    cue: 'Unlock up to $bridgeCount programs',
                    onTap: onOpenBridges,
                  ),
                ],
              );
            }

            final rows = <Widget>[];
            for (var i = 0; i < workflows.length; i += 2) {
              final left = workflows[i];
              final right = i + 1 < workflows.length ? workflows[i + 1] : null;
              rows.add(
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _TopicTile(
                          key: Key('topic-tile-${left.workflowId}'),
                          iconName: left.icon.wireValue,
                          title: left.shortTitle,
                          cue: left.homeCue ?? left.summaryLine,
                          onTap: () => onSelectWorkflow(left),
                        ),
                      ),
                      if (right != null) ...[
                        const SizedBox(width: 12),
                        Expanded(
                          child: _TopicTile(
                            key: Key('topic-tile-${right.workflowId}'),
                            iconName: right.icon.wireValue,
                            title: right.shortTitle,
                            cue: right.homeCue ?? right.summaryLine,
                            onTap: () => onSelectWorkflow(right),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
              rows.add(const SizedBox(height: 12));
            }
            rows.add(
              _TopicTile(
                key: const Key('topic-tile-bridges'),
                iconName: 'spark',
                title: 'Reuse one benefit letter',
                cue: 'Unlock up to $bridgeCount programs',
                onTap: onOpenBridges,
              ),
            );
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: rows,
            );
          },
        ),
        const SizedBox(height: 20),
        DecoratedBox(
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(
                color: palette.isHighContrast
                    ? palette.borderStrong
                    : palette.borderSubtle,
              ),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              runSpacing: 6,
              children: [
                Text(
                  'Helping a neighbor, patron, or tenant?',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: palette.inkSecondary),
                ),
                TextButton.icon(
                  onPressed: onOpenHelpers,
                  icon: CivicIcon(
                    'users',
                    size: 17,
                    color: palette.accentPrimary,
                  ),
                  label: const Text('Helper guide & flyer'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _TopicTile extends StatefulWidget {
  const _TopicTile({
    required this.iconName,
    required this.title,
    required this.cue,
    required this.onTap,
    super.key,
  });

  final String iconName;
  final String title;
  final String cue;
  final VoidCallback onTap;

  @override
  State<_TopicTile> createState() => _TopicTileState();
}

class _TopicTileState extends State<_TopicTile> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final palette = CivicPaletteExtension.of(context);
    final bg = palette.bgSurface;
    final border = _focused ? palette.focusRing : palette.interactiveBorder;
    final borderWidth = _focused ? 2.5 : palette.interactiveBorderWidth;
    final titleColor = palette.inkPrimary;
    final cueColor = palette.inkSecondary;

    return Semantics(
      container: true,
      button: true,
      child: Material(
        color: bg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(CivicDesignTokens.radiusMd),
          side: BorderSide(color: border, width: borderWidth),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onFocusChange: (focused) => setState(() => _focused = focused),
          onTap: widget.onTap,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                height: CivicDesignTokens.tileTopRuleWidth,
                color: palette.accentPrimary,
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 72),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: CivicIcon(
                          widget.iconName,
                          size: 22,
                          color: palette.accentPrimary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              widget.title,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.15,
                                color: titleColor,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              widget.cue,
                              style: TextStyle(fontSize: 14, color: cueColor),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: CivicIcon(
                          'arrow_right',
                          size: 18,
                          color: palette.accentPrimary,
                        ),
                      ),
                    ],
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
