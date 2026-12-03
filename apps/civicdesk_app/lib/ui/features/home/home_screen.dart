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
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: palette.accentSoft,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: palette.borderSubtle),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              child: Text(
                '${jurisdiction.name} · Offline open rules',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: palette.ruleInk,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Semantics(
          header: true,
          headingLevel: 1,
          child: Text(
            'What do you need help with today?',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Free, private, offline steps backed by primary law. Pick one topic:',
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: palette.inkSecondary),
        ),
        const SizedBox(height: 18),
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
        const SizedBox(height: 18),
        DecoratedBox(
          decoration: BoxDecoration(
            color: palette.bgSurface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: palette.isHighContrast
                  ? palette.borderStrong
                  : palette.borderSubtle,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              runSpacing: 6,
              children: [
                Text(
                  'Helping a neighbor, patron, or tenant?',
                  style: Theme.of(context).textTheme.bodyMedium,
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
    final iconBg = widget.highlighted ? palette.bgSurface : palette.accentSoft;
    final border = _focused
        ? palette.focusRing
        : widget.highlighted
        ? palette.selectedBorder
        : palette.interactiveBorder;
    final borderWidth = _focused
        ? 2.5
        : widget.highlighted
        ? 2.0
        : palette.interactiveBorderWidth;
    final cueColor = widget.highlighted
        ? palette.ruleInk
        : palette.inkSecondary;

    return Semantics(
      container: true,
      button: true,
      child: Material(
        color: bg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: border, width: borderWidth),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onFocusChange: (focused) => setState(() => _focused = focused),
          onTap: widget.onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 72),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              child: Row(
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: iconBg,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: SizedBox(
                      width: 38,
                      height: 38,
                      child: Center(
                        child: CivicIcon(
                          widget.iconName,
                          size: 20,
                          color: palette.accentPrimary,
                        ),
                      ),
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
                            color: palette.inkPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.cue,
                          style: TextStyle(fontSize: 14, color: cueColor),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  CivicIcon('arrow_right', size: 18, color: cueColor),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
