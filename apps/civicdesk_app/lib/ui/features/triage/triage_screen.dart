import 'package:civicdesk_core/civicdesk_core.dart';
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
    this.asOfOverride,
    super.key,
  });

  final RuleWorkflow workflow;
  final Map<String, LegalBridge> bridgesById;
  final CivicExternalLauncher launcher;
  final VoidCallback onBackToTopics;
  final ValueChanged<String> onOpenBridge;
  final String? asOfOverride;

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
        oldWidget.asOfOverride != widget.asOfOverride) {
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
        ? 'Step ${qState.stepNumber} of ${qState.totalSteps}: ${qState.question.prompt}'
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
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 10,
          runSpacing: 8,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: palette.accentSoft,
                borderRadius: BorderRadius.circular(CivicDesignTokens.radiusSm),
                border: Border.all(color: palette.selectedBorder),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    Text(
                      'Step ${state.stepNumber} of ${state.totalSteps}',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: palette.ruleInk,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    ExcludeSemantics(
                      child: Wrap(
                        spacing: 4,
                        runSpacing: 4,
                        children: [
                          for (var i = 1; i <= state.totalSteps; i++)
                            DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(2),
                                color: i <= state.stepNumber
                                    ? palette.accentPrimary
                                    : palette.bgSurface,
                                border: Border.all(
                                  color: palette.accentPrimary,
                                  width: 1.5,
                                ),
                              ),
                              child: const SizedBox(width: 8, height: 8),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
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
                    state.stepNumber == 1
                        ? jurisdiction.allTopicsLabel
                        : 'Back',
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

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            OutlinedButton.icon(
              onPressed: widget.onBackToTopics,
              icon: CivicIcon(
                'arrow_left',
                size: 17,
                color: palette.inkPrimary,
              ),
              label: Text(jurisdiction.allTopicsLabel),
            ),
            for (var i = 0; i < history.length; i++)
              OutlinedButton.icon(
                key: Key('answer-chip-${history[i].questionId}'),
                onPressed: () => _viewModel.rewindToStep(i),
                icon: CivicIcon(
                  'check',
                  size: 16,
                  color: palette.accentPrimary,
                ),
                label: Text(
                  '${history[i].optionLabel} · Change',
                  semanticsLabel: '${history[i].optionLabel}. Change answer',
                ),
              ),
            if (history.isNotEmpty)
              OutlinedButton.icon(
                onPressed: _viewModel.reset,
                icon: CivicIcon(
                  'arrow_left',
                  size: 16,
                  color: palette.inkPrimary,
                ),
                label: const Text('Start over'),
              ),
          ],
        ),
        const SizedBox(height: 14),
        ActionPassCard(
          workflow: widget.workflow,
          evaluation: eval,
          launcher: widget.launcher,
          onOpenBridge: widget.onOpenBridge,
          headingLevel: 1,
          headingFocusNode: _headingFocusNode,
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
                                fontSize: 17,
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
                                  fontSize: 15,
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
