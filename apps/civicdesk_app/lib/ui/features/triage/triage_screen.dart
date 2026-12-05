import 'package:civicdesk_core/civicdesk_core.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:material_ui/material_ui.dart';

import '../../core/theme/civic_theme.dart';
import '../../core/widgets/action_pass_card.dart';
import '../../core/widgets/civic_icon.dart';
import '../../core/widgets/external_link_launcher.dart';
import 'triage_view_model.dart';

/// Standard multi-step triage screen:
/// - Layer 0: 1 decision per screen with progress dots & Back/Start Over
/// - Layer 1: 1-Card Action Pass with editable answer-chip strip (WCAG 3.3.7)
class TriageScreen extends StatefulWidget {
  const TriageScreen({
    required this.workflow,
    required this.bridgesById,
    required this.launcher,
    required this.onBackToTopics,
    required this.onOpenBridge,
    this.forms = const [],
    this.onOpenInternalPath,
    this.asOfOverride,
    this.initialPathSegments = const [],
    super.key,
  });

  final RuleWorkflow workflow;
  final Map<String, LegalBridge> bridgesById;
  final List<FormDefinition> forms;
  final CivicExternalLauncher launcher;
  final VoidCallback onBackToTopics;
  final ValueChanged<String> onOpenBridge;
  final ValueChanged<String>? onOpenInternalPath;
  final String? asOfOverride;
  final List<String> initialPathSegments;

  @override
  State<TriageScreen> createState() => _TriageScreenState();
}

class _TriageScreenState extends State<TriageScreen> {
  late TriageViewModel _viewModel;
  final FocusNode _headingFocusNode = FocusNode();
  String _liveAnnouncement = '';
  String _lastTransitionKey = '';

  @override
  void initState() {
    super.initState();
    _viewModel = _createVm()..addListener(_handleViewModelChange);
    _lastTransitionKey = _computeTransitionKey();
  }

  @override
  void didUpdateWidget(covariant TriageScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.workflow.workflowId != widget.workflow.workflowId ||
        oldWidget.asOfOverride != widget.asOfOverride ||
        !listEquals(
          oldWidget.initialPathSegments,
          widget.initialPathSegments,
        )) {
      _viewModel
        ..removeListener(_handleViewModelChange)
        ..dispose();
      _viewModel = _createVm()..addListener(_handleViewModelChange);
      _lastTransitionKey = _computeTransitionKey();
      _liveAnnouncement = '';
    }
  }

  TriageViewModel _createVm() => TriageViewModel(
    workflow: widget.workflow,
    bridgesById: widget.bridgesById,
    asOfOverride: widget.asOfOverride,
    initialPathSegments: widget.initialPathSegments,
  );

  String _computeTransitionKey() {
    final qState = _viewModel.currentQuestionState;
    if (qState != null) {
      return 'q:${qState.question.id}:${qState.stepNumber}';
    }
    return 'pass:${_viewModel.history.length}';
  }

  void _handleViewModelChange() {
    final nextKey = _computeTransitionKey();
    if (nextKey == _lastTransitionKey) return;
    _lastTransitionKey = nextKey;

    final qState = _viewModel.currentQuestionState;
    _liveAnnouncement = qState != null
        ? (qState.stepNumber > 1 && qState.totalSteps > 1
              ? 'Question ${qState.stepNumber} of ${qState.totalSteps}: ${qState.question.prompt}'
              : qState.question.prompt)
        : 'Action Pass ready: ${widget.workflow.title}';

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _headingFocusNode.canRequestFocus) {
        _headingFocusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _viewModel
      ..removeListener(_handleViewModelChange)
      ..dispose();
    _headingFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = CivicPaletteExtension.of(context);
    final jurisdiction = JurisdictionRegistry.resolve(
      widget.workflow.jurisdiction,
    );

    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        final qState = _viewModel.currentQuestionState;
        return Column(
          children: [
            Semantics(
              container: true,
              liveRegion: true,
              label: _liveAnnouncement,
              child: const SizedBox.shrink(),
            ),
            Expanded(
              child: qState != null
                  ? _buildQuestionSurface(
                      context,
                      palette,
                      jurisdiction,
                      qState,
                    )
                  : _buildActionPassSurface(
                      context,
                      palette,
                      jurisdiction,
                      _viewModel.evaluation!,
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildQuestionSurface(
    BuildContext context,
    CivicPaletteExtension palette,
    JurisdictionConfig jurisdiction,
    ({
      TriageQuestion question,
      int questionIndex,
      int stepNumber,
      int totalSteps,
    })
    state,
  ) {
    final q = state.question;
    final showStep = state.stepNumber > 1 && state.totalSteps > 1;
    final scopeNote = q.scopeNote;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              key: const Key('triage-back-btn'),
              onPressed: () {
                if (!_viewModel.stepBack()) {
                  widget.onBackToTopics();
                }
              },
              icon: CivicIcon(
                'arrow_left',
                size: 17,
                color: palette.inkPrimary,
              ),
              label: Text(
                state.stepNumber == 1 ? jurisdiction.allTopicsLabel : 'Back',
              ),
            ),
            if (state.stepNumber > 1)
              OutlinedButton.icon(
                key: const Key('triage-reset-btn'),
                onPressed: _viewModel.reset,
                icon: CivicIcon(
                  'arrow_left',
                  size: 17,
                  color: palette.inkPrimary,
                ),
                label: const Text('Start over'),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Focus(
          focusNode: _headingFocusNode,
          canRequestFocus: true,
          skipTraversal: true,
          child: Semantics(
            header: true,
            headingLevel: 1,
            child: Text(
              q.prompt,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
          ),
        ),
        if (showStep) ...[
          const SizedBox(height: 6),
          Text(
            'Question ${state.stepNumber} of ${state.totalSteps}',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
        if (scopeNote != null) ...[
          const SizedBox(height: 8),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 4,
            runSpacing: 4,
            children: [
              Text(
                scopeNote.text,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              if (scopeNote.url case final url?)
                TextButton.icon(
                  onPressed: () {
                    if (url.startsWith('/') &&
                        widget.onOpenInternalPath != null) {
                      widget.onOpenInternalPath!(url);
                    } else {
                      widget.launcher.openUrl(context, url);
                    }
                  },
                  icon: CivicIcon(
                    url.startsWith('/') ? 'arrow_right' : 'external',
                    size: 15,
                    color: palette.accentPrimary,
                  ),
                  label: Text(scopeNote.linkLabel ?? 'Official link'),
                ),
            ],
          ),
        ],
        const SizedBox(height: 18),
        for (final opt in q.options) ...[
          _OptionTile(
            key: Key('triage-option-${q.id}-${opt.value}'),
            option: opt,
            onTap: () => _viewModel.selectOption(opt),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _buildActionPassSurface(
    BuildContext context,
    CivicPaletteExtension palette,
    JurisdictionConfig jurisdiction,
    EvaluationResult eval,
  ) {
    final history = _viewModel.history;

    final matched = eval.matchedCriteriaIds.toSet();
    final unlocked = eval.unlockedBridgeIds.toSet();
    final matchedForms = [
      for (final f in widget.forms)
        if (f.workflowIds.contains(widget.workflow.workflowId) &&
            ((f.criterionIds.isEmpty && f.bridgeIds.isEmpty) ||
                f.criterionIds.any(matched.contains) ||
                f.bridgeIds.any(unlocked.contains)))
          f,
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: widget.onBackToTopics,
            icon: CivicIcon('arrow_left', size: 17, color: palette.inkPrimary),
            label: Text(jurisdiction.allTopicsLabel),
          ),
        ),
        const SizedBox(height: 14),
        ActionPassCard(
          workflow: widget.workflow,
          evaluation: eval,
          launcher: widget.launcher,
          onOpenBridge: widget.onOpenBridge,
          onOpenInternalPath: widget.onOpenInternalPath,
          headingLevel: 1,
          headingFocusNode: _headingFocusNode,
          scenarioTrail: [for (final step in history) step.optionLabel],
          forms: matchedForms,
          asOfDate: widget.asOfOverride,
          onChangeScenario: history.isNotEmpty
              ? () => _viewModel.rewindToStep(history.length - 1)
              : null,
        ),
      ],
    );
  }
}

class _OptionTile extends StatefulWidget {
  const _OptionTile({required this.option, required this.onTap, super.key});

  final TriageOption option;
  final VoidCallback onTap;

  @override
  State<_OptionTile> createState() => _OptionTileState();
}

class _OptionTileState extends State<_OptionTile> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final palette = CivicPaletteExtension.of(context);
    final option = widget.option;

    return Semantics(
      container: true,
      button: true,
      child: Material(
        color: palette.bgSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(CivicDesignTokens.radiusMd),
          side: BorderSide(
            color: _focused ? palette.focusRing : palette.interactiveBorder,
            width: _focused ? 2.5 : palette.interactiveBorderWidth,
          ),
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
                constraints: const BoxConstraints(minHeight: 68),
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
                          option.icon.wireValue,
                          size: 22,
                          color: palette.accentPrimary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              option.label,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.15,
                                color: palette.inkPrimary,
                              ),
                            ),
                            if (option.cue != null &&
                                option.cue!.isNotEmpty) ...[
                              const SizedBox(height: 3),
                              Text(
                                option.cue!,
                                style: TextStyle(
                                  fontSize: 14,
                                  color: palette.inkSecondary,
                                ),
                              ),
                            ],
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
