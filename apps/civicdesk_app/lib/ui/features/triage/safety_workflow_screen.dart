import 'package:civicdesk_core/civicdesk_core.dart';
import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/civic_theme.dart';
import '../../core/widgets/action_pass_card.dart';
import '../../core/widgets/civic_icon.dart';
import '../../core/widgets/external_link_launcher.dart';
import '../../core/widgets/quick_exit_bar.dart';

/// Single-URL, RAM-only screen for `safety_sensitive: true` workflows
/// (`/or/lease-options`, `/or/id-records`).
///
/// Guarantees:
/// - Renders [QuickExitBar] (calm Exit button + triple-`Shift` wipe)
/// - Keeps branch switching strictly in RAM (never pushes sub-routes or
///   leaks sensitive choices into navigation history)
/// - Displays 24/7 confidential hotline support when configured on the workflow
class SafetyWorkflowScreen extends StatefulWidget {
  const SafetyWorkflowScreen({
    required this.workflow,
    required this.bridgesById,
    required this.launcher,
    required this.onQuickExit,
    required this.onBackToTopics,
    required this.onOpenBridge,
    this.asOfOverride,
    super.key,
  });

  final RuleWorkflow workflow;
  final Map<String, LegalBridge> bridgesById;
  final CivicExternalLauncher launcher;
  final VoidCallback onQuickExit;
  final VoidCallback onBackToTopics;
  final ValueChanged<String> onOpenBridge;
  final String? asOfOverride;

  @override
  State<SafetyWorkflowScreen> createState() => _SafetyWorkflowScreenState();
}

class _SafetyWorkflowScreenState extends State<SafetyWorkflowScreen> {
  int _selectedBranchIndex = 0;
  String _liveBranchAnnouncement = '';

  @override
  void didUpdateWidget(covariant SafetyWorkflowScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.workflow.workflowId != widget.workflow.workflowId) {
      _selectedBranchIndex = 0;
      _liveBranchAnnouncement = '';
    }
  }

  List<({String label, Map<String, String> answers})> _computeBranches() {
    final questions = widget.workflow.triageQuestions;
    if (questions.isEmpty) {
      return [(label: widget.workflow.shortTitle, answers: const {})];
    }

    final branches = <({String label, Map<String, String> answers})>[];
    void enumerate(int qIdx, Map<String, String> answers, List<String> labels) {
      var idx = qIdx;
      while (idx < questions.length &&
          !isQuestionVisible(questions[idx], answers)) {
        idx++;
      }
      if (idx >= questions.length) {
        branches.add((
          label: labels.isEmpty
              ? widget.workflow.shortTitle
              : labels.join(' · '),
          answers: Map<String, String>.unmodifiable(answers),
        ));
        return;
      }
      final q = questions[idx];
      for (final opt in q.options) {
        enumerate(
          idx + 1,
          {...answers, q.id: opt.value},
          [...labels, opt.label],
        );
      }
    }

    enumerate(0, const {}, const []);
    return branches;
  }

  @override
  Widget build(BuildContext context) {
    final palette = CivicPaletteExtension.of(context);
    final jurisdiction = JurisdictionRegistry.resolve(
      widget.workflow.jurisdiction,
    );
    final asOf = widget.asOfOverride ?? resolveAsOfDate();
    final branches = _computeBranches();
    final safeIdx = _selectedBranchIndex.clamp(0, branches.length - 1);
    final activeBranch = branches[safeIdx];
    final evaluation = evaluateWorkflow(
      widget.workflow,
      activeBranch.answers,
      asOf,
      widget.bridgesById,
    );
    final support = widget.workflow.supportLine;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        QuickExitBar(
          onQuickExit: () {
            setState(() {
              _selectedBranchIndex = 0;
              _liveBranchAnnouncement = '';
            });
            widget.onQuickExit();
          },
        ),
        const SizedBox(height: 12),
        if (support != null) ...[
          ClipRRect(
            borderRadius: palette.isHighContrast
                ? BorderRadius.circular(CivicDesignTokens.radiusMd)
                : const BorderRadius.horizontal(
                    right: Radius.circular(CivicDesignTokens.radiusMd),
                  ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: palette.bgSubtle,
                border: palette.isHighContrast
                    ? Border.all(color: palette.borderStrong, width: 2.0)
                    : Border(
                        left: BorderSide(
                          color: palette.accentPrimary,
                          width: CivicDesignTokens.accentBarWidth,
                        ),
                      ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    Text(
                      support.label,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    OutlinedButton.icon(
                      onPressed: () =>
                          widget.launcher.openUrl(context, support.phoneHref),
                      icon: CivicIcon(
                        'phone',
                        size: 17,
                        color: palette.accentPrimary,
                      ),
                      label: Text(support.phoneDisplay),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: widget.onBackToTopics,
            icon: CivicIcon('arrow_left', size: 17, color: palette.inkPrimary),
            label: Text(jurisdiction.allTopicsLabel),
          ),
        ),
        const SizedBox(height: 12),
        Semantics(
          header: true,
          headingLevel: 1,
          child: Text(
            widget.workflow.title,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          widget.workflow.summaryLine,
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: palette.inkSecondary),
        ),
        if (branches.length > 1) ...[
          const SizedBox(height: 14),
          Semantics(
            header: true,
            headingLevel: 2,
            child: Text(
              'Choose your situation (stays in memory only):',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          const SizedBox(height: 8),
          Semantics(
            role: SemanticsRole.tabBar,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var i = 0; i < branches.length; i++)
                  _BranchTabChip(
                    key: Key('safety-branch-tab-$i'),
                    label: branches[i].label,
                    selected: i == safeIdx,
                    onTap: () => setState(() {
                      _selectedBranchIndex = i;
                      _liveBranchAnnouncement = 'Showing ${branches[i].label}';
                    }),
                  ),
              ],
            ),
          ),
          Semantics(
            container: true,
            liveRegion: true,
            label: _liveBranchAnnouncement,
            child: const SizedBox.shrink(),
          ),
        ],
        const SizedBox(height: 14),
        Semantics(
          role: branches.length > 1 ? SemanticsRole.tabPanel : null,
          child: ActionPassCard(
            workflow: widget.workflow,
            evaluation: evaluation,
            launcher: widget.launcher,
            onOpenBridge: widget.onOpenBridge,
            headingOverride: branches.length > 1 ? activeBranch.label : null,
            headingLevel: 2,
          ),
        ),
      ],
    );
  }
}

class _BranchTabChip extends StatelessWidget {
  const _BranchTabChip({
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = CivicPaletteExtension.of(context);
    final fg = selected ? palette.ruleInk : palette.inkPrimary;
    return MergeSemantics(
      child: Semantics(
        role: SemanticsRole.tab,
        selected: selected,
        child: OutlinedButton(
          onPressed: onTap,
          style:
              OutlinedButton.styleFrom(
                minimumSize: const Size(48, 48),
                backgroundColor: selected
                    ? palette.accentSoft
                    : palette.bgSurface,
                foregroundColor: fg,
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
              if (selected) ...[
                CivicIcon('check', size: 16, color: fg),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  label,
                  style: TextStyle(fontWeight: FontWeight.w700, color: fg),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
