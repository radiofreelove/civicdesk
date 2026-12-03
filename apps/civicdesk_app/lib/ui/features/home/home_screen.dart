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
    super.key,
  });

  final CivicRegistryBundle bundle;
  final ValueChanged<RuleWorkflow> onSelectWorkflow;
  final VoidCallback onOpenBridges;
  final VoidCallback onOpenHelpers;
  final JurisdictionConfig jurisdiction;

  @override
  Widget build(BuildContext context) {
    final palette = CivicPaletteExtension.of(context);
    final workflows = bundle.workflows;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
      children: [
        Semantics(
          header: true,
          headingLevel: 1,
          child: Text(
            'What do you need help with today?',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 4,
          children: [
            Text(
              'Free, private, offline steps backed by primary law. Pick one topic:',
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: palette.inkSecondary),
            ),
            Text(
              '${jurisdiction.name} · Offline open rules',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ],
        ),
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
                    cue: 'Unlock up to ${bundle.bridges.length} programs',
                    highlighted: true,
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
                cue: 'Unlock up to ${bundle.bridges.length} programs',
                highlighted: true,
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
                  label: const Text('Helper guide & QR'),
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
    this.highlighted = false,
    super.key,
  });

  final String iconName;
  final String title;
  final String cue;
  final VoidCallback onTap;
  final bool highlighted;

  @override
  State<_TopicTile> createState() => _TopicTileState();
}

class _TopicTileState extends State<_TopicTile> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final palette = CivicPaletteExtension.of(context);
    final bg = widget.highlighted ? palette.accentSoft : palette.bgSurface;
    final border = _focused
        ? palette.focusRing
        : widget.highlighted
        ? palette.selectedBorder
        : palette.interactiveBorder;
    final borderWidth = _focused
        ? 2.5
        : widget.highlighted
        ? (palette.isHighContrast ? 2.0 : 1.5)
        : palette.interactiveBorderWidth;
    final titleColor = widget.highlighted
        ? palette.ruleInk
        : palette.inkPrimary;
    final cueColor = widget.highlighted
        ? palette.ruleInk
        : palette.inkSecondary;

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
              if (!widget.highlighted)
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
                    crossAxisAlignment: widget.highlighted
                        ? CrossAxisAlignment.center
                        : CrossAxisAlignment.start,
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
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.15,
                                color: titleColor,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              widget.cue,
                              style: TextStyle(fontSize: 15, color: cueColor),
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
