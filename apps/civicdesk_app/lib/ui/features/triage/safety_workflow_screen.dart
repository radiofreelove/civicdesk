import 'package:civicdesk_core/civicdesk_core.dart';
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
    this.forms = const [],
    this.asOfOverride,
    this.onOpenInternalPath,
    super.key,
  });

  final RuleWorkflow workflow;
  final Map<String, LegalBridge> bridgesById;
  final List<FormDefinition> forms;
  final CivicExternalLauncher launcher;
  final VoidCallback onQuickExit;
  final VoidCallback onBackToTopics;
  final ValueChanged<String> onOpenBridge;
  final String? asOfOverride;

  /// Opens a CivicDesk-internal sequence-note link (e.g. `/or/renters/`).
  final ValueChanged<String>? onOpenInternalPath;

  @override
  State<SafetyWorkflowScreen> createState() => _SafetyWorkflowScreenState();
}

class _SafetyWorkflowScreenState extends State<SafetyWorkflowScreen> {
  Map<String, String> _answers = {};
  String _liveBranchAnnouncement = '';

  @override
  void initState() {
    super.initState();
    _initDefaultAnswers();
  }

  @override
  void didUpdateWidget(covariant SafetyWorkflowScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.workflow.workflowId != widget.workflow.workflowId) {
      _initDefaultAnswers();
      _liveBranchAnnouncement = '';
    }
  }

  void _initDefaultAnswers() {
    final defaults = <String, String>{};
    for (final q in widget.workflow.triageQuestions) {
      if (q.options.isNotEmpty) {
        defaults[q.id] = q.options.first.value;
      }
    }
    _answers = defaults;
  }

  ({
    List<TriageQuestion> visibleQuestions,
    Map<String, String> effectiveAnswers,
    List<String> selectedLabels,
  })
  _resolveVisibleState() {
    final visibleQuestions = <TriageQuestion>[];
    final effective = <String, String>{};
    final labels = <String>[];

    for (final q in widget.workflow.triageQuestions) {
      if (!isQuestionVisible(q, effective) || q.options.isEmpty) continue;
      final selectedVal = _answers[q.id];
      final opt = q.options.firstWhere(
        (o) => o.value == selectedVal,
        orElse: () => q.options.first,
      );
      visibleQuestions.add(q);
      effective[q.id] = opt.value;
      labels.add(opt.label);
    }

    return (
      visibleQuestions: visibleQuestions,
      effectiveAnswers: Map<String, String>.unmodifiable(effective),
      selectedLabels: labels,
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = CivicPaletteExtension.of(context);
    final jurisdiction = JurisdictionRegistry.resolve(
      widget.workflow.jurisdiction,
    );
    final asOf =
        widget.asOfOverride ?? resolveAsOfDate(jurisdiction: jurisdiction);
    final state = _resolveVisibleState();
    final evaluation = evaluateWorkflow(
      widget.workflow,
      state.effectiveAnswers,
      asOf,
      widget.bridgesById,
    );
    final support = widget.workflow.supportLine;
    final textScale = MediaQuery.textScalerOf(context).scale(14.0) / 14.0;
    final labels = state.selectedLabels;
    final headingOverride = labels.isNotEmpty
        ? labels.first
        : widget.workflow.shortTitle;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        QuickExitBar(
          onQuickExit: () {
            setState(() {
              _initDefaultAnswers();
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
          'Options stay in memory only so selections never leave this page.',
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: palette.inkSecondary),
        ),
        if (state.visibleQuestions.isNotEmpty) ...[
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final q in state.visibleQuestions) ...[
                    Text(
                      q.prompt,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: palette.inkPrimary,
                      ),
                    ),
                    if (q.scopeNote case final scopeNote?) ...[
                      const SizedBox(height: 4),
                      Text(
                        scopeNote.text,
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: palette.inkSecondary),
                      ),
                    ],
                    const SizedBox(height: 6),
                    SegmentedButton<String>(
                      key: Key('safety-segment-${q.id}'),
                      direction:
                          (constraints.maxWidth < 420 ||
                              textScale >= 1.5 ||
                              q.options.length > 3)
                          ? Axis.vertical
                          : Axis.horizontal,
                      segments: [
                        for (final opt in q.options)
                          ButtonSegment<String>(
                            value: opt.value,
                            label: Text(opt.label),
                          ),
                      ],
                      selected: {state.effectiveAnswers[q.id]!},
                      onSelectionChanged: (values) {
                        final nextVal = values.first;
                        final chosenOpt = q.options.firstWhere(
                          (o) => o.value == nextVal,
                          orElse: () => q.options.first,
                        );
                        setState(() {
                          _answers[q.id] = nextVal;
                          _liveBranchAnnouncement =
                              'Showing ${chosenOpt.label}';
                        });
                      },
                    ),
                    const SizedBox(height: 12),
                  ],
                  for (final q in widget.workflow.triageQuestions)
                    if (!state.visibleQuestions.any((v) => v.id == q.id) &&
                        q.hiddenNote != null)
                      Semantics(
                        container: true,
                        liveRegion: true,
                        child: Padding(
                          key: Key('safety-hidden-note-${q.id}'),
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Text(
                            q.hiddenNote!,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: palette.inkSecondary),
                          ),
                        ),
                      ),
                ],
              );
            },
          ),
          Semantics(
            container: true,
            liveRegion: true,
            label: _liveBranchAnnouncement,
            child: const SizedBox.shrink(),
          ),
        ],
        const SizedBox(height: 6),
        ActionPassCard(
          workflow: widget.workflow,
          evaluation: evaluation,
          launcher: widget.launcher,
          onOpenBridge: widget.onOpenBridge,
          onOpenInternalPath: widget.onOpenInternalPath,
          headingOverride: headingOverride,
          headingLevel: 2,
          asOfDate: widget.asOfOverride ?? asOf,
          forms: [
            for (final f in widget.forms)
              if (f.workflowIds.contains(widget.workflow.workflowId) &&
                  ((f.criterionIds.isEmpty && f.bridgeIds.isEmpty) ||
                      f.criterionIds.any(
                        evaluation.matchedCriteriaIds.contains,
                      ) ||
                      f.bridgeIds.any(evaluation.unlockedBridgeIds.contains)))
                f,
          ],
        ),
      ],
    );
  }
}
