import 'package:civicdesk_core/civicdesk_core.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/civic_theme.dart';
import 'authority_pill.dart';
import 'civic_icon.dart';
import 'clock_card.dart';
import 'external_link_launcher.dart';
import 'packet_prep_section.dart';
import 'proof_strip.dart';

/// Complete Layer 1 (1-Card Action Pass) + Layer 2 (collapsed Packet Prep,
/// Legal Proof Drawer & Printable Legal Cover Slip) widget backed directly by
/// [EvaluationResult] from `packages/civicdesk_core`.
class ActionPassCard extends StatefulWidget {
  const ActionPassCard({
    required this.workflow,
    required this.evaluation,
    required this.launcher,
    required this.onOpenBridge,
    this.onOpenInternalPath,
    this.headingOverride,
    this.headingLevel = 1,
    this.headingFocusNode,
    this.scenarioTrail = const [],
    this.onChangeScenario,
    this.forms = const [],
    this.asOfDate,
    super.key,
  });

  final RuleWorkflow workflow;
  final EvaluationResult evaluation;
  final CivicExternalLauncher launcher;
  final ValueChanged<String> onOpenBridge;
  final ValueChanged<String>? onOpenInternalPath;
  final String? headingOverride;
  final int headingLevel;
  final FocusNode? headingFocusNode;
  final List<String> scenarioTrail;
  final VoidCallback? onChangeScenario;
  final List<FormDefinition> forms;
  final String? asOfDate;

  @override
  State<ActionPassCard> createState() => _ActionPassCardState();
}

class _ActionPassCardState extends State<ActionPassCard> {
  int? _pastLeadStepOrder;
  bool _bilingualCoverSlip = false;

  @override
  void didUpdateWidget(covariant ActionPassCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.evaluation != widget.evaluation) {
      _pastLeadStepOrder = null;
      _bilingualCoverSlip = false;
    }
  }

  RuleWorkflow get workflow => widget.workflow;
  EvaluationResult get evaluation => widget.evaluation;
  CivicExternalLauncher get launcher => widget.launcher;
  ValueChanged<String> get onOpenBridge => widget.onOpenBridge;
  ValueChanged<String>? get onOpenInternalPath => widget.onOpenInternalPath;
  String? get headingOverride => widget.headingOverride;
  int get headingLevel => widget.headingLevel;
  FocusNode? get headingFocusNode => widget.headingFocusNode;
  List<String> get scenarioTrail => widget.scenarioTrail;
  VoidCallback? get onChangeScenario => widget.onChangeScenario;
  List<FormDefinition> get forms => widget.forms;
  String? get asOfDate => widget.asOfDate;

  @override
  Widget build(BuildContext context) {
    final palette = CivicPaletteExtension.of(context);
    final jurisdiction = JurisdictionRegistry.resolve(workflow.jurisdiction);
    final matched = evaluation.matchedCriteria;
    final leadStepOrder = _pastLeadStepOrder;
    final orderedMatched = leadStepOrder == null
        ? matched
        : [
            ...matched.where((c) => c.actionStep.order == leadStepOrder),
            ...matched.where((c) => c.actionStep.order != leadStepOrder),
          ];
    final subHeadingLevel = (headingLevel + 1).clamp(1, 6);
    final seenSequenceUrls = <String>{};
    final sequenceNotes = <QuestionScopeNote>[
      for (final c in matched)
        if (c.sequenceNote case final note?
            when note.url != null && seenSequenceUrls.add(note.url!))
          note,
    ];
    final matchedUnlockSteps = matched
        .where((c) => (c.unlocksBridges ?? const []).isNotEmpty)
        .length;
    final showUnlockBox =
        evaluation.unlockedBridges.isNotEmpty &&
        (!evaluation.hasConfirmedBenefitLetter ||
            evaluation.unlockedBridges.length > matchedUnlockSteps);

    final trackClocks = [
      for (final c in evaluation.clocks)
        if (c.trigger != ClockTrigger.renewalCycle) c,
    ];
    final canUnifyClocks =
        trackClocks.length > 1 &&
        trackClocks.every(
          (c) =>
              c.days > 0 &&
              c.trigger == trackClocks.first.trigger &&
              c.alternateDays == null &&
              (c.mailExtraDays ?? 0) == 0,
        );
    final scheduleClocks = [
      for (final c in evaluation.clocks)
        if (c.trigger == ClockTrigger.renewalCycle) c,
    ];

    final allModes = {for (final c in matched) c.decisionMode};

    final headingText = Semantics(
      header: true,
      headingLevel: headingLevel,
      child: Text(
        headingOverride ?? workflow.title,
        style: Theme.of(context).textTheme.headlineSmall,
      ),
    );

    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(CivicDesignTokens.radiusLg),
        side: BorderSide(
          color: palette.interactiveBorder,
          width: palette.interactiveBorderWidth,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: CivicDesignTokens.topRuleWidth,
            color: palette.accentPrimary,
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header row + scenario context line + authority summary
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.start,
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 460),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          headingFocusNode != null
                              ? Focus(
                                  focusNode: headingFocusNode,
                                  canRequestFocus: true,
                                  skipTraversal: true,
                                  child: headingText,
                                )
                              : headingText,
                          if (scenarioTrail.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 4,
                              runSpacing: 4,
                              children: [
                                Text(
                                  scenarioTrail.join(' · '),
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                                if (onChangeScenario != null) ...[
                                  Text(
                                    '·',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall,
                                  ),
                                  TextButton(
                                    key: const Key('scenario-change-btn'),
                                    onPressed: onChangeScenario,
                                    child: const Text('Change'),
                                  ),
                                ],
                              ],
                            ),
                          ],
                          const SizedBox(height: 4),
                          Text(
                            'Your pass checklist: print or show at the counter.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    if (allModes.length == 1)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AuthorityPill(mode: allModes.first),
                          const SizedBox(height: 2),
                          Text(
                            allModes.first.shortMeaning,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      )
                    else if (allModes.length > 1)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const AuthorityPill.mixed(),
                          const SizedBox(height: 2),
                          Text(
                            DecisionMode.mixedSublineFor(allModes),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                  ],
                ),
                for (final seq in sequenceNotes) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 4,
                    runSpacing: 4,
                    children: [
                      Text(
                        seq.text,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      TextButton.icon(
                        onPressed: () {
                          final url = seq.url!;
                          if (url.startsWith('/') &&
                              onOpenInternalPath != null) {
                            onOpenInternalPath!(url);
                          } else {
                            launcher.openUrl(context, url);
                          }
                        },
                        icon: CivicIcon(
                          seq.url!.startsWith('/') ? 'arrow_right' : 'external',
                          size: 15,
                          color: palette.accentPrimary,
                        ),
                        label: Text(seq.linkLabel ?? 'See related step'),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 14),
                const Divider(),
                const SizedBox(height: 14),

                // Steps list (flat hairline-divided Courthouse ledger rows)
                Semantics(
                  header: true,
                  headingLevel: subHeadingLevel,
                  child: Text(
                    'Next steps',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                const SizedBox(height: 6),
                for (var i = 0; i < orderedMatched.length; i++)
                  _stepRow(
                    context,
                    palette,
                    orderedMatched[i],
                    i + 1,
                    isLast: i == orderedMatched.length - 1,
                    showMode: allModes.length > 1,
                    isLeadStep:
                        leadStepOrder != null &&
                        orderedMatched[i].actionStep.order == leadStepOrder,
                    isPastStep:
                        leadStepOrder != null &&
                        orderedMatched[i].actionStep.order == 1 &&
                        leadStepOrder != 1,
                  ),

                // Clocks & live statutory deadline calculator
                if (trackClocks.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 14),
                  if (canUnifyClocks)
                    UnifiedClockCard(
                      clocks: trackClocks,
                      workflowTitle: workflow.shortTitle,
                      workflowId: workflow.workflowId,
                      dateLabel: trackClocks.first.trigger.baseDateLabel,
                      jurisdictionCode: workflow.jurisdiction,
                      safetySensitive: workflow.safetySensitive,
                      onPastLeadStepChanged: (lead) {
                        if (_pastLeadStepOrder != lead) {
                          setState(() => _pastLeadStepOrder = lead);
                        }
                      },
                    )
                  else
                    for (var i = 0; i < trackClocks.length; i++) ...[
                      ClockCard(
                        clock: trackClocks[i],
                        workflowTitle: workflow.shortTitle,
                        workflowId: workflow.workflowId,
                        dateLabel: _clockDateLabel(
                          trackClocks[i],
                          trackClocks.where((c) => c.days > 0).length,
                        ),
                        index: i,
                        jurisdictionCode: workflow.jurisdiction,
                        safetySensitive: workflow.safetySensitive,
                        onPastLeadStepChanged: (lead) {
                          if (_pastLeadStepOrder != lead) {
                            setState(() => _pastLeadStepOrder = lead);
                          }
                        },
                      ),
                      if (i < trackClocks.length - 1)
                        const SizedBox(height: 12),
                    ],
                ],

                if (scheduleClocks.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  for (final sc in scheduleClocks)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: ClipRRect(
                        borderRadius: palette.isHighContrast
                            ? BorderRadius.circular(CivicDesignTokens.radiusSm)
                            : const BorderRadius.horizontal(
                                right: Radius.circular(
                                  CivicDesignTokens.radiusSm,
                                ),
                              ),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: palette.bgSubtle,
                            border: palette.isHighContrast
                                ? Border.all(
                                    color: palette.borderStrong,
                                    width: 2.0,
                                  )
                                : Border(
                                    left: BorderSide(
                                      color: palette.accentPrimary,
                                      width: CivicDesignTokens.accentBarWidth,
                                    ),
                                  ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Text(
                              '${sc.deadlineLabel}: ${sc.consequence}',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],

                // Structured Proofs + Oververification Shield
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 14),
                ProofStrip(criteria: matched, headingLevel: subHeadingLevel),

                // Unlocked Rung 5 / 6 Legal Bridges
                if (showUnlockBox) ...[
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 14),
                  Semantics(
                    header: true,
                    headingLevel: subHeadingLevel,
                    child: Text(
                      evaluation.hasConfirmedBenefitLetter
                          ? 'With your benefit letter, you can also:'
                          : 'Related legal bridge:',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final b in evaluation.unlockedBridges)
                        OutlinedButton.icon(
                          key: Key('unlock-bridge-${b.bridgeId}'),
                          onPressed: () => onOpenBridge(b.bridgeId),
                          icon: CivicIcon(
                            'spark',
                            size: 17,
                            color: palette.accentPrimary,
                          ),
                          label: Text(b.unlockChip),
                        ),
                    ],
                  ),
                ],

                // Layer 2 Collapsed Drawers: Form Packet Prep, Printable Legal Cover Slip + Legal Proof Drawer
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 10),
                if (forms.isNotEmpty) ...[
                  PacketPrepSection(
                    workflow: workflow,
                    evaluation: evaluation,
                    forms: forms,
                    asOfDate: asOfDate,
                  ),
                  const SizedBox(height: 8),
                ],
                if (matched.any(
                  (c) => c.actionStep.coverSlipNote?.trim().isNotEmpty ?? false,
                )) ...[
                  _coverSlipDrawer(context, palette, matched),
                  const SizedBox(height: 8),
                ],
                _legalProofDrawer(
                  context,
                  palette,
                  matched,
                  subHeadingLevel,
                  showFoldedBridges:
                      !showUnlockBox && evaluation.unlockedBridges.isNotEmpty,
                ),

                // Human Fallback & Non-Legal-Advice Disclaimer (from JurisdictionConfig)
                const SizedBox(height: 14),
                const Divider(),
                const SizedBox(height: 12),
                Text(
                  '${jurisdiction.helplineHeading} For ${jurisdiction.helplinePurpose.toLowerCase()}, '
                  'call ${jurisdiction.helplineShortPhone} '
                  '(${jurisdiction.helplineTollFreeDisplay}) or ${jurisdiction.helplineSmsNote}. '
                  'For free legal aid, use ${jurisdiction.legalAidName}.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => launcher.openUrl(
                        context,
                        jurisdiction.helplineTollFreeHref,
                      ),
                      icon: CivicIcon(
                        'phone',
                        size: 17,
                        color: palette.accentPrimary,
                      ),
                      label: Text(
                        '${jurisdiction.helplinePurpose} (${jurisdiction.helplineShortPhone})',
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => launcher.openUrl(
                        context,
                        jurisdiction.legalAidDirectoryUrl,
                      ),
                      icon: CivicIcon(
                        'external',
                        size: 17,
                        color: palette.accentPrimary,
                      ),
                      label: Text(
                        '${jurisdiction.legalAidPurpose}: ${jurisdiction.legalAidName}',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'Not government or legal advice. Independent open rules checked '
                  '${formatHumanDate(workflow.lastVerified)}.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _stepRow(
    BuildContext context,
    CivicPaletteExtension palette,
    RuleCriterion c,
    int stepNumber, {
    required bool isLast,
    bool showMode = true,
    bool isLeadStep = false,
    bool isPastStep = false,
  }) {
    final jurisdiction = JurisdictionRegistry.resolve(
      widget.workflow.jurisdiction,
    );
    final followUps = c.actionStep.alsoUpdate;
    final hasPassportFollowUp =
        followUps?.any(
          (item) => item.label.toLowerCase().contains('passport'),
        ) ??
        false;
    final followUpsLabel = hasPassportFollowUp
        ? 'Also update: passport & birth record'
        : 'Also update: ${jurisdiction.name} birth record';
    final feeText = normalizeFeeLabel(c.actionStep.feeLabel);
    final channelText = formatChannelsPhrase(c.actionStep.channels);
    final officialUrl = c.actionStep.officialUrl;
    final officialLabel = c.actionStep.officialLabel ?? 'Open official form';
    final calloutNote = c.actionStep.calloutNote;
    final isInCourt = c.decisionMode == DecisionMode.inCourt;

    return DecoratedBox(
      key: Key('action-step-${c.id}'),
      decoration: BoxDecoration(
        color: isLeadStep ? palette.judgeBg : null,
        borderRadius: isLeadStep
            ? const BorderRadius.horizontal(
                right: Radius.circular(CivicDesignTokens.radiusSm),
              )
            : null,
        border: isLeadStep
            ? (palette.isHighContrast
                  ? Border.all(color: palette.borderStrong, width: 2.0)
                  : Border(
                      left: BorderSide(
                        color: palette.judgeBorder,
                        width: CivicDesignTokens.accentBarWidth,
                      ),
                    ))
            : isLast
            ? null
            : Border(
                bottom: BorderSide(
                  color: palette.isHighContrast
                      ? palette.borderStrong
                      : palette.borderSubtle,
                ),
              ),
      ),
      child: Padding(
        padding: isLeadStep
            ? const EdgeInsets.all(12)
            : EdgeInsets.only(
                top: stepNumber == 1 ? 4 : 12,
                bottom: isLast ? 4 : 12,
              ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 28),
                child: Text(
                  '$stepNumber.',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                    color: palette.accentPrimary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (isLeadStep) ...[
                    Text(
                      'Start here (deadline passed)',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: palette.judgeInk,
                      ),
                    ),
                    const SizedBox(height: 2),
                  ],
                  Text(
                    c.actionStep.label,
                    semanticsLabel: 'Step $stepNumber: ${c.actionStep.label}',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: isPastStep ? palette.inkSecondary : null,
                    ),
                  ),
                  if (calloutNote != null && calloutNote.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    DecoratedBox(
                      key: Key('step-callout-${c.id}'),
                      decoration: BoxDecoration(
                        color: isInCourt ? palette.courtBg : palette.bgSubtle,
                        borderRadius: const BorderRadius.horizontal(
                          right: Radius.circular(CivicDesignTokens.radiusSm),
                        ),
                        border: palette.isHighContrast
                            ? Border.all(
                                color: palette.borderStrong,
                                width: 2.0,
                              )
                            : Border(
                                left: BorderSide(
                                  color: isInCourt
                                      ? palette.courtBorder
                                      : palette.accentPrimary,
                                  width: CivicDesignTokens.accentBarWidth,
                                ),
                              ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        child: Text(
                          calloutNote,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                fontWeight: isInCourt
                                    ? FontWeight.w700
                                    : FontWeight.w400,
                                color: isInCourt
                                    ? palette.courtInk
                                    : palette.inkPrimary,
                              ),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (feeText.isNotEmpty)
                        Text(
                          feeText,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      if (channelText.isNotEmpty) ...[
                        if (feeText.isNotEmpty)
                          Text(
                            '·',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        Text(
                          channelText,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                      if (showMode) ...[
                        if (feeText.isNotEmpty || channelText.isNotEmpty)
                          Text(
                            '·',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        AuthorityPill(mode: c.decisionMode, compact: true),
                      ],
                    ],
                  ),
                  if (followUps != null && followUps.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    ExpansionTile(
                      shape: const Border(),
                      collapsedShape: const Border(),
                      tilePadding: const EdgeInsets.symmetric(horizontal: 4),
                      childrenPadding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
                      title: Text(
                        followUpsLabel,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      children: [
                        for (final item in followUps)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${item.label}: ${item.detail}',
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                                const SizedBox(height: 4),
                                TextButton.icon(
                                  onPressed: () =>
                                      launcher.openUrl(context, item.url),
                                  icon: CivicIcon(
                                    'external',
                                    size: 16,
                                    color: palette.accentPrimary,
                                  ),
                                  label: Text('Open ${item.label}'),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ],
                  if (officialUrl != null) ...[
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () => launcher.openUrl(context, officialUrl),
                      icon: CivicIcon(
                        'external',
                        size: 17,
                        color: palette.accentPrimary,
                      ),
                      label: Text(
                        officialLabel,
                        semanticsLabel:
                            '$officialLabel for ${c.actionStep.label}',
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _coverSlipDrawer(
    BuildContext context,
    CivicPaletteExtension palette,
    List<RuleCriterion> matched,
  ) {
    const steward = JurisdictionRegistry.steward;
    final coverNotes = [
      for (final c in matched)
        if (c.actionStep.coverSlipNote case final note?
            when note.trim().isNotEmpty)
          note.trim(),
    ];
    final englishCore = coverNotes.join(' ');
    final attribution =
        'Laws checked ${formatHumanDate(workflow.lastVerified)} via ${steward.siteName} (${workflow.workflowId}).';
    final spanishSummary = _buildSpanishCoverSummary(matched);
    final slipBody = _bilingualCoverSlip
        ? '$spanishSummary\n\nEnglish: $englishCore\n\n$attribution'
        : '$englishCore\n\n$attribution';
    final headingText = _bilingualCoverSlip
        ? 'Hoja de presentaci\u00F3n legal biling\u00FCe / Bilingual legal cover slip:'
        : 'Cover slip (printed law-citation sheet to attach to your form or notice):';
    final blanksText = _bilingualCoverSlip
        ? 'Nombre / Name: __________________   Fecha / Date: ____________   N.\u00BA de caso o ID / Case or ID #: ______________'
        : 'Name: ________________________   Date: ______________   Case / ID #: __________________';

    return Material(
      color: palette.bgSubtle,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(CivicDesignTokens.radiusMd),
        side: BorderSide(
          color: palette.interactiveBorder,
          width: palette.interactiveBorderWidth,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        key: const Key('cover-slip-drawer'),
        shape: const Border(),
        collapsedShape: const Border(),
        leading: CivicIcon('document', size: 20, color: palette.accentPrimary),
        title: const Text(
          'Printable legal cover slip',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              headingText,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              blanksText,
              semanticsLabel:
                  'Blank lines for your name, date, and case or ID number',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(slipBody, style: Theme.of(context).textTheme.bodyMedium),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  key: const Key('copy-cover-slip-btn'),
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: slipBody));
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Copied cover slip text.')),
                    );
                  },
                  icon: CivicIcon('copy', size: 17, color: palette.inkPrimary),
                  label: const Text('Copy cover slip'),
                ),
                Semantics(
                  toggled: _bilingualCoverSlip,
                  child: OutlinedButton.icon(
                    key: const Key('toggle-bilingual-slip-btn'),
                    onPressed: () => setState(
                      () => _bilingualCoverSlip = !_bilingualCoverSlip,
                    ),
                    icon: CivicIcon(
                      'globe',
                      size: 17,
                      color: _bilingualCoverSlip
                          ? palette.ruleInk
                          : palette.inkPrimary,
                    ),
                    label: const Text('Espa\u00F1ol / Bilingual'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _legalProofDrawer(
    BuildContext context,
    CivicPaletteExtension palette,
    List<RuleCriterion> matched,
    int subHeadingLevel, {
    required bool showFoldedBridges,
  }) {
    const steward = JurisdictionRegistry.steward;
    final citeHeadingLevel = (subHeadingLevel + 1).clamp(1, 6);
    final primaryCite = matched.isNotEmpty ? matched.first.cite : null;
    final emailReportUrl = buildEmailMismatchUrl(
      workflow: workflow,
      citation: primaryCite,
      steward: steward,
    );
    final mismatchUrl = buildMismatchIssueUrl(
      workflow: workflow,
      citation: primaryCite,
      steward: steward,
    );

    return Material(
      color: palette.bgSubtle,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(CivicDesignTokens.radiusMd),
        side: BorderSide(
          color: palette.interactiveBorder,
          width: palette.interactiveBorderWidth,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        key: const Key('legal-proof-drawer'),
        shape: const Border(),
        collapsedShape: const Border(),
        leading: CivicIcon('book', size: 20, color: palette.accentPrimary),
        title: const Text(
          'Law, dates & official links',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'What the status labels mean',
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                for (final mode in DecisionMode.values)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: Text(
                      '${mode.label}: ${mode.meaning}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
              ],
            ),
          ),
          if (showFoldedBridges) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final b in evaluation.unlockedBridges)
                    OutlinedButton.icon(
                      key: Key('unlock-bridge-${b.bridgeId}'),
                      onPressed: () => onOpenBridge(b.bridgeId),
                      icon: CivicIcon(
                        'spark',
                        size: 17,
                        color: palette.accentPrimary,
                      ),
                      label: Text(b.unlockChip),
                    ),
                ],
              ),
            ),
          ],
          for (final c in matched)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: palette.bgSurface,
                  borderRadius: BorderRadius.circular(
                    CivicDesignTokens.radiusSm,
                  ),
                  border: Border.all(
                    color: palette.isHighContrast
                        ? palette.borderStrong
                        : palette.borderSubtle,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        headingLevel: citeHeadingLevel,
                        child: Text(
                          c.cite,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${c.authorityLayer.label} · ${c.decisionMode.label} · '
                        'Effective ${formatHumanDate(c.effectiveFrom ?? workflow.effectiveFrom)} · '
                        'Verified ${formatHumanDate(c.sourceRetrieved)}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        c.verification.legallySufficient,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      if (c.discretion case final d?) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Discretion: ${d.authorityHolder} (${d.bounds})',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                      if (c.verification.ruleGuardrail != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Key rule: ${c.verification.ruleGuardrail}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                      if (c.backgroundReference case final bg?) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Background note: ${bg.note}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        if (bg.url != c.sourceUrl) ...[
                          const SizedBox(height: 4),
                          TextButton.icon(
                            onPressed: () => launcher.openUrl(context, bg.url),
                            icon: CivicIcon(
                              'external',
                              size: 16,
                              color: palette.accentPrimary,
                            ),
                            label: Text(
                              '${bg.label} (${Uri.tryParse(bg.url)?.host.replaceFirst(RegExp(r'^www\.'), '') ?? bg.url})',
                            ),
                          ),
                        ],
                      ],
                      const SizedBox(height: 6),
                      TextButton.icon(
                        onPressed: () => launcher.openUrl(context, c.sourceUrl),
                        icon: CivicIcon(
                          'external',
                          size: 16,
                          color: palette.accentPrimary,
                        ),
                        label: Text(
                          'Read primary law source',
                          semanticsLabel:
                              'Read primary law source for ${c.cite}',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          const SizedBox(height: 4),
          const Divider(),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Agency disagreed or asked for extra paper? Never include personal or case details. Verified fixes are logged publicly.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      key: const Key('report-mismatch-email-btn'),
                      onPressed: () =>
                          launcher.openUrl(context, emailReportUrl),
                      icon: CivicIcon(
                        'mail',
                        size: 17,
                        color: palette.accentPrimary,
                      ),
                      label: Text(
                        'Email ${steward.stewardName} (${steward.stewardEmail})',
                      ),
                    ),
                    OutlinedButton.icon(
                      key: const Key('report-mismatch-github-btn'),
                      onPressed: () => launcher.openUrl(context, mismatchUrl),
                      icon: CivicIcon(
                        'external',
                        size: 17,
                        color: palette.accentPrimary,
                      ),
                      label: const Text('Report on GitHub'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static const _passportStayIds = <String>{
    'fed_passport_orr_stay',
    'fed_passport_ssa_sex_marker_litigation',
  };

  static String _buildSpanishCoverSummary(List<RuleCriterion> matched) {
    final hasPassportStay = matched.any((c) => _passportStayIds.contains(c.id));
    final nonPassportCites = matched
        .where((c) => !_passportStayIds.contains(c.id))
        .map((c) => c.cite)
        .toSet()
        .join('; ');
    final allCites = matched.map((c) => c.cite).toSet().join('; ');
    const passportWarning =
        'Aviso sobre pasaportes: No env\u00EDe por correo un pasaporte vigente con marcador de sexo actualizado o marcador X; los pasaportes existentes siguen siendo v\u00E1lidos hasta su vencimiento.';
    if (hasPassportStay) {
      if (nonPassportCites.isNotEmpty) {
        return 'Espa\u00F1ol (resumen): Presento este aviso o solicitud por escrito conforme a $nonPassportCites. Solicito confirmaci\u00F3n por escrito de recibo y de los pr\u00F3ximos pasos. $passportWarning';
      }
      return 'Espa\u00F1ol (resumen): $passportWarning';
    }
    return 'Espa\u00F1ol (resumen): Presento este aviso o solicitud por escrito conforme a $allCites. Solicito confirmaci\u00F3n por escrito de recibo y de los pr\u00F3ximos pasos.';
  }

  static String buildMismatchIssueUrl({
    required RuleWorkflow workflow,
    String? citation,
    SiteStewardConfig steward = JurisdictionRegistry.steward,
  }) {
    final params = workflow.safetySensitive
        ? const <String, String>{'template': 'rule-mismatch.yml'}
        : <String, String>{
            'template': 'rule-mismatch.yml',
            'title': 'Rule mismatch: ${workflow.workflowId}',
            'workflow': workflow.workflowId,
            'citation': ?citation,
          };
    return Uri.parse(
      '${steward.repoUrl}/issues/new',
    ).replace(queryParameters: params).toString();
  }

  static String buildEmailMismatchUrl({
    required RuleWorkflow workflow,
    String? citation,
    SiteStewardConfig steward = JurisdictionRegistry.steward,
  }) {
    if (workflow.safetySensitive) {
      const subject = 'CivicDesk rule error (no personal details)';
      const body =
          'Reminder: Never include your name, case number, address, or personal details. Verified rule fixes are logged publicly.\n\n'
          'What did the agency, landlord, or court ask for or say?';
      return 'mailto:${steward.stewardEmail}?subject=${Uri.encodeComponent(subject)}&body=${Uri.encodeComponent(body)}';
    }
    final subject = 'CivicDesk rule error: ${workflow.workflowId}';
    final bodyLines = <String>[
      'Page: ${steward.siteOrigin}/${workflow.slug}/',
      if (citation != null) 'Rule cited: $citation',
      '',
      'Reminder: Never include your name, case number, address, or personal details. Verified rule fixes are logged publicly.',
      '',
      'What did the agency, landlord, or court ask for or say?',
    ];
    return 'mailto:${steward.stewardEmail}?subject=${Uri.encodeComponent(subject)}&body=${Uri.encodeComponent(bodyLines.join('\n'))}';
  }

  static String _clockDateLabel(RuleClock clock, int totalComputable) {
    final base = clock.trigger.baseDateLabel;
    if (totalComputable > 1 && clock.days > 0) {
      return '$base (${clock.days} days)';
    }
    return base;
  }
}
