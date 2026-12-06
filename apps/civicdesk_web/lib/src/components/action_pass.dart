import 'package:civicdesk_core/civicdesk_core.dart';
import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import 'authority_pill.dart';
import 'clock_card.dart';
import 'icon_svg.dart';
import 'proof_strip.dart';
import 'web_helpers.dart';

/// Layer 1 (1-Card Action Pass, <=150 visible words) + Layer 2 collapsed native
/// `<details>` drawers (Follow-up updates, Printable Legal Cover Slip, Legal Proof
/// Drawer). All jurisdiction chrome comes from [JurisdictionConfig].
class ActionPassBlock extends StatelessComponent {
  const ActionPassBlock({
    required this.workflow,
    required this.evaluation,
    required this.chips,
    required this.passId,
    required this.standalone,
    required this.routePath,
    this.headingLevel = 1,
    this.showBackToTopics = false,
    this.sectionLabel,
    this.ariaLabel,
    this.scenarioChips = const [],
    this.forms = const [],
    this.stateRoutes = StateRoutePaths.singleStateRoot,
    this.steward = JurisdictionRegistry.steward,
    super.key,
  });

  final RuleWorkflow workflow;
  final EvaluationResult evaluation;
  final List<AnswerChip> chips;
  final String passId;
  final bool standalone;
  final String routePath;
  final int headingLevel;
  final bool showBackToTopics;
  final String? sectionLabel;
  final String? ariaLabel;
  final List<String> scenarioChips;
  final List<FormDefinition> forms;
  final StateRoutePaths stateRoutes;
  final SiteStewardConfig steward;

  @override
  Component build(BuildContext context) {
    final jurisdiction = JurisdictionRegistry.resolve(workflow.jurisdiction);
    final hasNoticeClock = evaluation.clocks.any(
      (clk) =>
          clk.days > 0 &&
          (clk.trigger == ClockTrigger.noticeDate ||
              clk.trigger == ClockTrigger.serviceDate),
    );
    final followUps = [
      for (final c in evaluation.matchedCriteria) ...?c.actionStep.alsoUpdate,
    ];
    final hasPassportFollowUp = followUps.any(
      (item) => item.label.toLowerCase().contains('passport'),
    );
    final followUpsLabel = hasPassportFollowUp
        ? 'Also update: passport & birth record'
        : 'Also update: ${jurisdiction.name} birth record';
    final coverNotes = [
      for (final c in evaluation.matchedCriteria) ?c.actionStep.coverSlipNote,
    ];
    final seenSequenceUrls = <String>{};
    final sequenceNotes = <QuestionScopeNote>[
      for (final c in evaluation.matchedCriteria)
        if (c.sequenceNote case final note?
            when note.url != null && seenSequenceUrls.add(note.url!))
          note,
    ];
    final matchedUnlockSteps = evaluation.matchedCriteria
        .where((c) => (c.unlocksBridges ?? const []).isNotEmpty)
        .length;
    final showUnlockBox =
        evaluation.unlockedBridges.isNotEmpty &&
        (!evaluation.hasConfirmedBenefitLetter ||
            evaluation.unlockedBridges.length > matchedUnlockSteps);

    final primaryCite = evaluation.matchedCriteria.isNotEmpty
        ? evaluation.matchedCriteria.first.cite
        : null;
    final mismatchUrl = buildMismatchUrl(
      routePath: routePath,
      workflowId: workflow.workflowId,
      citation: primaryCite,
      safetySensitive: workflow.safetySensitive,
      steward: steward,
    );
    final emailReportUrl = buildEmailMismatchUrl(
      routePath: routePath,
      workflowId: workflow.workflowId,
      citation: primaryCite,
      safetySensitive: workflow.safetySensitive,
      steward: steward,
    );

    final displayHeading = !standalone && sectionLabel != null
        ? sectionLabel!
        : workflow.shortTitle;
    final ariaSection =
        ariaLabel ?? sectionLabel ?? '${workflow.shortTitle} action pass';

    return Component.fragment([
      if (standalone && showBackToTopics)
        div(classes: 'cd-step-meta cd-no-print', [
          a(href: stateRoutes.topicsHref, classes: 'cd-back-link', [
            const IconSvg('arrow_left', small: true),
            span([Component.text(jurisdiction.allTopicsLabel)]),
          ]),
        ]),
      section(
        classes: 'cd-pass',
        attributes: {'aria-label': ariaSection},
        [
          div(classes: 'cd-pass-head', [
            div(classes: 'cd-pass-title-group', [
              headingLevel == 1
                  ? h1([Component.text(displayHeading)])
                  : h2([Component.text(displayHeading)]),
              if (standalone && chips.isNotEmpty)
                p(classes: 'cd-scenario-line', [
                  for (var i = 0; i < chips.length; i++) ...[
                    if (i > 0) const RawText(' &middot; '),
                    a(href: chips[i].editHref, classes: 'cd-scenario-chip', [
                      Component.text(chips[i].label),
                    ]),
                  ],
                  const RawText(' &middot; '),
                  a(href: chips.last.editHref, classes: 'cd-scenario-change', [
                    const Component.text('Change'),
                  ]),
                ]),
              const div(classes: 'cd-pass-purpose-row', [
                p(classes: 'cd-pass-purpose', [
                  Component.text(
                    'Your pass checklist: print or show at the counter.',
                  ),
                ]),
                button(
                  type: ButtonType.button,
                  classes:
                      'cd-btn cd-btn-secondary cd-btn-compact cd-no-print cd-js-only',
                  attributes: {
                    'data-cd-print': 'true',
                    'data-cd-pass-print': 'true',
                  },
                  [
                    IconSvg('printer', small: true),
                    span([Component.text('Print')]),
                  ],
                ),
              ]),
            ]),
            PassHeaderAuthority(
              modes: evaluation.decisionModes,
              primary: evaluation.primaryDecisionMode,
            ),
          ]),
          for (final seq in sequenceNotes)
            p(classes: 'cd-sequence-note', [
              Component.text('${seq.text} '),
              a(href: seq.url!, [
                Component.text(seq.linkLabel ?? 'See related step'),
              ]),
              const Component.text('.'),
            ]),
          // Step 1 sits directly under the header (matching Flutter's
          // ActionPassCard); clocks and proof follow as supporting detail.
          _buildStepsSection(),
          if (workflow.noticeMatcher case final nm? when hasNoticeClock)
            div(classes: 'cd-notice-box', [
              RawText(CivicIcons.renderNoticeMatcherSvg(nm.highlightLabel)),
              p(classes: 'cd-notice-text', [
                strong([Component.text('${nm.title}:')]),
                Component.text(' ${nm.hint}'),
              ]),
            ]),
          ClockStack(
            clocks: evaluation.clocks,
            workflowId: workflow.workflowId,
            passId: passId,
            jurisdictionCode: workflow.jurisdiction,
            safetySensitive: workflow.safetySensitive,
          ),
          ProofStrip(
            proofRequired: evaluation.proofRequired,
            proofChoiceGroups: evaluation.proofChoiceGroups,
          ),
          if (evaluation.oververificationWarnings.isNotEmpty)
            div(classes: 'cd-shield-box', [
              const strong([Component.text('Proof check:')]),
              Component.text(' ${evaluation.oververificationWarnings.first}'),
            ]),
          if (showUnlockBox)
            div(classes: 'cd-unlock-box', [
              p(classes: 'cd-section-label', [
                Component.text(
                  evaluation.hasConfirmedBenefitLetter
                      ? 'With your benefit letter, you can also:'
                      : 'Related legal bridge:',
                ),
              ]),
              div(classes: 'cd-unlock-list', [
                for (final b in evaluation.unlockedBridges)
                  a(
                    href: '${stateRoutes.bridgesHref}#${b.bridgeId}',
                    classes: 'cd-unlock-chip',
                    [
                      const IconSvg('key', small: true),
                      span([Component.text(b.unlockChip)]),
                    ],
                  ),
              ]),
            ]),
          if (followUps.isNotEmpty)
            details(
              classes: 'cd-details',
              attributes: {'data-cd-print-open': 'true'},
              [
                DetailsSummary(iconName: 'id_card', label: followUpsLabel),
                div(classes: 'cd-details-body', [
                  ul(classes: 'cd-proof-list', [
                    for (final item in followUps)
                      li([
                        strong([Component.text('${item.label}:')]),
                        Component.text(' ${item.detail} '),
                        a(href: item.url, [
                          Component.text(
                            'Official instructions (${sourceHostLabel(item.url)})',
                          ),
                        ]),
                      ]),
                  ]),
                ]),
              ],
            ),
          if (coverNotes.isNotEmpty)
            details(
              classes: 'cd-details',
              attributes: {
                'data-cd-cover-details': 'true',
                'data-cd-print-open': 'true',
              },
              [
                const DetailsSummary(
                  iconName: 'document',
                  label: 'Printable legal cover slip',
                ),
                div(classes: 'cd-details-body', [
                  div(
                    classes: 'cd-cover-slip',
                    attributes: {
                      'data-cd-slip-cites': evaluation.matchedCriteria
                          .map((c) => c.cite)
                          .toSet()
                          .join('; '),
                    },
                    [
                      const p(classes: 'cd-slip-heading', [
                        strong([
                          span(classes: 'cd-slip-en-only', [
                            Component.text(
                              'Cover slip (printed law-citation sheet to attach to your form or notice):',
                            ),
                          ]),
                          span(classes: 'cd-slip-bilingual-only', [
                            span(attributes: {'lang': 'es'}, [
                              Component.text(
                                'Hoja de presentaci\u00F3n legal biling\u00FCe',
                              ),
                            ]),
                            Component.text(' / Bilingual legal cover slip:'),
                          ]),
                        ]),
                      ]),
                      p([
                        span(
                          classes: 'cd-slip-es',
                          attributes: const {'lang': 'es'},
                          [
                            Component.text(
                              _buildSpanishCoverSummary(
                                evaluation.matchedCriteria,
                              ),
                            ),
                          ],
                        ),
                        const span(classes: 'cd-slip-bilingual-only', [
                          Component.text('English: '),
                        ]),
                        span(classes: 'cd-slip-en', [
                          Component.text(coverNotes.join(' ')),
                        ]),
                      ]),
                      const p(classes: 'cd-slip-blanks', [
                        span(classes: 'cd-slip-en-only', [
                          Component.text(
                            'Name: ________________________ \u00A0 Date: ______________ \u00A0 Case / ID #: __________________',
                          ),
                        ]),
                        span(classes: 'cd-slip-bilingual-only', [
                          span(attributes: {'lang': 'es'}, [
                            Component.text('Nombre'),
                          ]),
                          Component.text(' / Name: __________________ \u00A0 '),
                          span(attributes: {'lang': 'es'}, [
                            Component.text('Fecha'),
                          ]),
                          Component.text(' / Date: ____________ \u00A0 '),
                          span(attributes: {'lang': 'es'}, [
                            Component.text('N.\u00BA de caso o ID'),
                          ]),
                          Component.text(' / Case or ID #: ______________'),
                        ]),
                      ]),
                      p([
                        Component.text(
                          'Laws checked ${formatHumanDate(workflow.lastVerified)} via ${steward.siteName} (${workflow.workflowId}).',
                        ),
                      ]),
                    ],
                  ),
                  const div(classes: 'cd-tools-row cd-no-print cd-js-only', [
                    button(
                      type: ButtonType.button,
                      classes: 'cd-btn',
                      attributes: {'data-cd-print': 'true'},
                      [
                        IconSvg('printer', small: true),
                        span([Component.text('Print with cover slip')]),
                      ],
                    ),
                    button(
                      type: ButtonType.button,
                      classes: 'cd-btn cd-btn-secondary',
                      attributes: {'data-cd-copy-slip': 'true'},
                      [
                        IconSvg('copy', small: true),
                        span([Component.text('Copy cover slip')]),
                      ],
                    ),
                    button(
                      type: ButtonType.button,
                      classes: 'cd-btn cd-btn-secondary',
                      attributes: {
                        'data-cd-slip-bilingual': 'true',
                        'aria-pressed': 'false',
                      },
                      [
                        IconSvg('globe', small: true),
                        span([
                          span(attributes: {'lang': 'es'}, [
                            Component.text('Espa\u00F1ol'),
                          ]),
                          Component.text(' / Bilingual'),
                        ]),
                      ],
                    ),
                    span(
                      classes: 'cd-copy-status',
                      attributes: {
                        'data-cd-copy-status': 'true',
                        'aria-live': 'polite',
                      },
                      [],
                    ),
                  ]),
                ]),
              ],
            ),
          if (forms.isNotEmpty)
            _buildPacketPrepDrawer(
              benefitDeeming: evaluation.hasConfirmedBenefitLetter,
            ),
          _buildProofDrawer(
            jurisdiction: jurisdiction,
            showFoldedBridges:
                !showUnlockBox && evaluation.unlockedBridges.isNotEmpty,
            coverNotesEmpty: coverNotes.isEmpty,
            emailReportUrl: emailReportUrl,
            mismatchUrl: mismatchUrl,
          ),
          _buildPassFooter(jurisdiction),
        ],
      ),
    ]);
  }

  Component _buildPacketPrepDrawer({required bool benefitDeeming}) {
    final formIdsAttr = [for (final f in forms) f.formId].join(',');
    return details(
      classes: 'cd-details cd-no-print',
      attributes: {
        'data-cd-packet': 'true',
        'data-form-ids': formIdsAttr,
        'data-benefit-deeming': '$benefitDeeming',
        'data-safety': '${workflow.safetySensitive}',
      },
      [
        const DetailsSummary(
          iconName: 'document',
          label: 'Form packet prep (optional)',
        ),
        div(classes: 'cd-details-body', [
          const p(classes: 'cd-clock-note', [
            Component.text(
              'Optional filled forms and notices. Stays on this screen only and clears when you close this tab.',
            ),
          ]),
          div(
            classes: 'cd-pkt-fallback',
            attributes: {'data-cd-packet-fallback': 'true'},
            [
              ul(classes: 'cd-proof-list', [
                for (final f in forms)
                  _buildNoJsFormSummaryItem(f, benefitDeeming: benefitDeeming),
              ]),
            ],
          ),
          const div(
            classes: 'cd-pkt-mount',
            attributes: {'data-cd-packet-mount': 'true'},
            [],
          ),
        ]),
      ],
    );
  }

  Component _buildNoJsFormSummaryItem(
    FormDefinition form, {
    required bool benefitDeeming,
  }) {
    final preview = evaluateDisclosure(
      form,
      hasBenefitDeeming: form.usesBenefitDeeming && benefitDeeming,
    );
    final withheldCount = preview.withheldFields.length;
    final withheldNote = withheldCount > 0
        ? ', $withheldCount unneeded items left out by law'
        : '';
    return li([
      strong([Component.text(form.shortTitle)]),
      Component.text(
        ' (${form.cite}): ${preview.exportableFields.length} lines filled$withheldNote. ',
      ),
      if (form.bundledPdfAsset case final pdfHref?) ...[
        a(href: pdfHref, const [Component.text('Blank PDF')]),
        const Component.text(' \u00B7 '),
      ],
      a(href: form.officialPdfUrl ?? form.sourceUrl, [
        Component.text(
          'Official source (${sourceHostLabel(form.officialPdfUrl ?? form.sourceUrl)})',
        ),
      ]),
    ]);
  }

  Component _buildStepsSection() {
    final showStepAuthority = evaluation.decisionModes.length > 1;
    return div(classes: 'cd-pass-section', [
      ol(classes: 'cd-steps', [
        for (var idx = 0; idx < evaluation.matchedCriteria.length; idx++)
          _buildStepItem(
            evaluation.matchedCriteria[idx],
            idx + 1,
            showStepAuthority: showStepAuthority,
          ),
      ]),
    ]);
  }

  Component _buildStepItem(
    RuleCriterion c,
    int num, {
    required bool showStepAuthority,
  }) {
    final feeText = normalizeFeeLabel(c.actionStep.feeLabel);
    final channelText = formatChannelsPhrase(c.actionStep.channels);
    final officialUrl = c.actionStep.officialUrl;
    final officialLabel = c.actionStep.officialLabel ?? 'Open official page';

    return li(
      classes: 'cd-step-item',
      attributes: {
        'data-cd-step-order': '${c.actionStep.order}',
        'data-cd-orig-idx': '$num',
      },
      [
        span(
          classes: 'cd-step-num',
          attributes: {'aria-hidden': 'true'},
          [Component.text('$num.')],
        ),
        div(classes: 'cd-step-body', [
          p(classes: 'cd-step-title', [Component.text(c.actionStep.label)]),
          if (c.actionStep.calloutNote case final callout?)
            p(
              classes:
                  'cd-step-callout cd-step-callout-${c.decisionMode.wireValue}',
              [Component.text(callout)],
            ),
          p(classes: 'cd-step-meta-line', [
            Component.text(feeText),
            if (channelText.isNotEmpty) ...[
              const RawText(' &middot; '),
              Component.text(channelText),
            ],
            if (showStepAuthority) ...[
              const RawText(' &middot; '),
              AuthorityPill(c.decisionMode, compact: true),
            ],
          ]),
          if (officialUrl != null)
            div(classes: 'cd-meta-row', [
              a(href: officialUrl, classes: 'cd-official-link', [
                const IconSvg('external', small: true),
                span([Component.text(officialLabel)]),
              ]),
            ]),
        ]),
      ],
    );
  }

  Component _buildProofDrawer({
    required JurisdictionConfig jurisdiction,
    required bool showFoldedBridges,
    required bool coverNotesEmpty,
    required String emailReportUrl,
    required String mismatchUrl,
  }) {
    final modes = evaluation.decisionModes;
    return details(
      classes: 'cd-details',
      attributes: {'data-cd-print-open': 'true'},
      [
        const DetailsSummary(
          iconName: 'scale',
          label: 'Law, dates & official links',
        ),
        div(classes: 'cd-details-body', [
          if (modes.isNotEmpty)
            p([
              for (var i = 0; i < modes.length; i++) ...[
                if (i > 0) const Component.text(' '),
                strong([Component.text('${modes[i].label}:')]),
                Component.text(' ${modes[i].meaning}'),
              ],
            ]),
          p([
            Component.text(
              'Effective from ${formatHumanDate(workflow.effectiveFrom)}. Laws checked ${formatHumanDate(workflow.lastVerified)}.',
            ),
          ]),
          if (evaluation.clocks.isNotEmpty)
            ul(classes: 'cd-proof-list', [
              for (final clk in evaluation.clocks)
                li([
                  strong([Component.text('${clk.deadlineLabel}:')]),
                  Component.text(' ${clk.consequence}'),
                ]),
            ]),
          ul(classes: 'cd-proof-list', [
            for (final c in evaluation.matchedCriteria)
              li([
                strong([Component.text(c.cite)]),
                Component.text(
                  ' (${c.authorityLayer.label}, checked ${formatHumanDate(c.sourceRetrieved)}): ${c.verification.legallySufficient}',
                ),
                if (c.discretion case final d?)
                  Component.text(
                    ' Discretion: ${d.authorityHolder} (${d.bounds})',
                  ),
                if (c.verification.commonOververification case final over?)
                  Component.text(' Proof protection: $over'),
                if (c.verification.ruleGuardrail case final guard?)
                  Component.text(' Key rule: $guard'),
                const Component.text(' '),
                a(href: c.sourceUrl, [
                  Component.text('${c.cite} (${sourceHostLabel(c.sourceUrl)})'),
                ]),
                if (c.backgroundReference case final bg?) ...[
                  Component.text('. Background note: ${bg.note}'),
                  if (bg.url != c.sourceUrl) ...[
                    const Component.text(' '),
                    a(href: bg.url, [
                      Component.text(
                        '${bg.label} (${sourceHostLabel(bg.url)})',
                      ),
                    ]),
                  ],
                ],
              ]),
          ]),
          if (showFoldedBridges)
            p([
              const strong([Component.text('Legal bridge:')]),
              const Component.text(' '),
              for (var i = 0; i < evaluation.unlockedBridges.length; i++) ...[
                if (i > 0) const Component.text(', '),
                a(
                  href:
                      '${stateRoutes.bridgesHref}#${evaluation.unlockedBridges[i].bridgeId}',
                  [Component.text(evaluation.unlockedBridges[i].toLabel)],
                ),
              ],
              const Component.text('.'),
            ]),
          if (evaluation.potentialBridges.isNotEmpty)
            p([
              const strong([
                Component.text('If you get a benefit letter later:'),
              ]),
              const Component.text(' '),
              for (var i = 0; i < evaluation.potentialBridges.length; i++) ...[
                if (i > 0) const Component.text(', '),
                a(
                  href:
                      '${stateRoutes.bridgesHref}#${evaluation.potentialBridges[i].bridgeId}',
                  [Component.text(evaluation.potentialBridges[i].toLabel)],
                ),
              ],
              const Component.text('.'),
            ]),
          p([
            strong([Component.text(jurisdiction.helplineHeading)]),
            Component.text(
              ' For ${jurisdiction.helplinePurpose.toLowerCase()}, call ',
            ),
            a(href: 'tel:${jurisdiction.helplineShortPhone}', [
              Component.text(jurisdiction.helplineShortPhone),
            ]),
            const Component.text(' or '),
            a(href: jurisdiction.helplineTollFreeHref, [
              Component.text(
                nonBreakingHyphens(jurisdiction.helplineTollFreeDisplay),
              ),
            ]),
            Component.text(
              ' (TTY: dial 711) or ${jurisdiction.helplineSmsNote}. For free legal aid, search ',
            ),
            a(href: jurisdiction.legalAidDirectoryUrl, [
              Component.text(jurisdiction.legalAidName),
            ]),
            const Component.text('.'),
          ]),
          if (coverNotesEmpty)
            const div(classes: 'cd-tools-row cd-no-print cd-js-only', [
              button(
                type: ButtonType.button,
                classes: 'cd-btn cd-btn-secondary',
                attributes: {'data-cd-print': 'true'},
                [
                  IconSvg('printer', small: true),
                  span([Component.text('Print')]),
                ],
              ),
            ]),
          p(classes: 'cd-no-print', [
            const Component.text('Agency disagreed or asked for extra paper? '),
            a(href: emailReportUrl, [
              Component.text(
                'Email ${steward.stewardName} (${steward.stewardEmail})',
              ),
            ]),
            const Component.text(' or '),
            a(href: mismatchUrl, const [Component.text('report on GitHub')]),
            const Component.text(
              '. Never include personal or case details. Verified fixes are logged publicly.',
            ),
          ]),
        ]),
      ],
    );
  }

  Component _buildPassFooter(JurisdictionConfig jurisdiction) {
    return div(classes: 'cd-pass-footer', [
      p(classes: 'cd-pass-help', [
        Component.text('${jurisdiction.helplinePurpose}: call '),
        a(href: 'tel:${jurisdiction.helplineShortPhone}', [
          Component.text(jurisdiction.helplineShortPhone),
        ]),
        const RawText(' &middot; '),
        Component.text('${jurisdiction.legalAidPurpose}: '),
        a(href: jurisdiction.legalAidDirectoryUrl, [
          Component.text(jurisdiction.legalAidName),
        ]),
      ]),
      p(classes: 'cd-pass-disclaimer', [
        Component.text('Checked ${formatHumanDate(workflow.lastVerified)}'),
        const RawText(' &middot; Not government or legal advice.'),
      ]),
    ]);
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
}
