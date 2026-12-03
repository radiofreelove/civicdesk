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
  final SiteStewardConfig steward;

  @override
  Component build(BuildContext context) {
    final jurisdiction = JurisdictionRegistry.resolve(workflow.jurisdiction);
    final hasNoticeClock = evaluation.clocks.any(
      (clk) => clk.trigger == ClockTrigger.noticeDate,
    );
    final followUps = [
      for (final c in evaluation.matchedCriteria) ...?c.actionStep.alsoUpdate,
    ];
    final coverNotes = [
      for (final c in evaluation.matchedCriteria) ?c.actionStep.coverSlipNote,
    ];

    final primaryCite = evaluation.matchedCriteria.isNotEmpty
        ? evaluation.matchedCriteria.first.cite
        : null;
    final mismatchUrl = buildMismatchUrl(
      routePath: routePath,
      workflowId: workflow.workflowId,
      lastVerified: workflow.lastVerified,
      citation: primaryCite,
      steward: steward,
    );
    final emailReportUrl = buildEmailMismatchUrl(
      routePath: routePath,
      workflowId: workflow.workflowId,
      citation: primaryCite,
      steward: steward,
    );

    final displayHeading = !standalone && sectionLabel != null
        ? sectionLabel!
        : workflow.shortTitle;
    final ariaSection = sectionLabel ?? '${workflow.shortTitle} action pass';

    return Component.fragment([
      if (standalone && showBackToTopics)
        div(classes: 'cd-step-meta cd-no-print', [
          a(href: '/', classes: 'cd-back-link', [
            const IconSvg('arrow_left', small: true),
            span([Component.text(jurisdiction.allTopicsLabel)]),
          ]),
        ]),
      if (standalone && chips.isNotEmpty)
        nav(
          classes: 'cd-chip-row',
          attributes: {'aria-label': 'Your choices'},
          [
            const span(classes: 'cd-chip-label', [Component.text('Choices:')]),
            for (final ch in chips)
              a(href: ch.editHref, classes: 'cd-answer-chip', [
                const IconSvg('check', small: true),
                span([Component.text(ch.label)]),
              ]),
            a(
              href: '/${workflow.slug}/',
              classes: 'cd-chip-reset cd-no-print',
              const [Component.text('Start over')],
            ),
          ],
        ),
      section(
        classes: 'cd-pass',
        attributes: {'aria-label': ariaSection},
        [
          div(classes: 'cd-pass-head', [
            headingLevel == 1
                ? h1([Component.text(displayHeading)])
                : h2([Component.text(displayHeading)]),
            PassHeaderAuthority(
              modes: evaluation.decisionModes,
              primary: evaluation.primaryDecisionMode,
            ),
          ]),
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
          _buildStepsSection(),
          if (evaluation.unlockedBridges.isNotEmpty)
            div(classes: 'cd-unlock-box', [
              const p(classes: 'cd-section-label', [
                Component.text('Letter unlocks'),
              ]),
              div(classes: 'cd-unlock-list', [
                for (final b in evaluation.unlockedBridges)
                  a(
                    href: '/bridges/#${b.bridgeId}',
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
                const DetailsSummary(
                  iconName: 'id_card',
                  label: 'Also update: passport & birth record',
                ),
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
                  div(classes: 'cd-cover-slip', [
                    const p(classes: 'cd-slip-heading', [
                      strong([
                        Component.text(
                          'Attach this slip to your notice or form:',
                        ),
                      ]),
                    ]),
                    p([Component.text(coverNotes.join(' '))]),
                    const p(classes: 'cd-slip-blanks', [
                      Component.text(
                        'Name: ________________________ \u00A0 Date: ______________ \u00A0 Case / ID #: __________________',
                      ),
                    ]),
                    p([
                      Component.text(
                        'Laws checked ${formatHumanDate(workflow.lastVerified)} via ${steward.siteName} (${workflow.workflowId}).',
                      ),
                    ]),
                  ]),
                  const div(classes: 'cd-tools-row cd-no-print', [
                    button(
                      type: ButtonType.button,
                      classes: 'cd-btn',
                      attributes: {'data-cd-print': 'true'},
                      [
                        IconSvg('printer', small: true),
                        span([Component.text('Print this pass')]),
                      ],
                    ),
                    button(
                      type: ButtonType.button,
                      classes: 'cd-btn cd-btn-secondary',
                      attributes: {'data-cd-copy-slip': 'true'},
                      [
                        IconSvg('copy', small: true),
                        span([Component.text('Copy text')]),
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
          _buildProofDrawer(
            jurisdiction: jurisdiction,
            coverNotesEmpty: coverNotes.isEmpty,
            emailReportUrl: emailReportUrl,
            mismatchUrl: mismatchUrl,
          ),
          _buildPassFooter(jurisdiction),
        ],
      ),
    ]);
  }

  Component _buildStepsSection() {
    return div(classes: 'cd-pass-section', [
      ol(classes: 'cd-steps', [
        for (var idx = 0; idx < evaluation.matchedCriteria.length; idx++)
          _buildStepItem(evaluation.matchedCriteria[idx], idx + 1),
      ]),
    ]);
  }

  Component _buildStepItem(RuleCriterion c, int num) {
    final officialLabel = c.actionStep.officialLabel ?? 'Official site';
    return li(classes: 'cd-step-item', [
      span(
        classes: 'cd-step-num',
        attributes: {'aria-hidden': 'true'},
        [Component.text('$num.')],
      ),
      div(classes: 'cd-step-body', [
        p(classes: 'cd-step-title', [Component.text(c.actionStep.label)]),
        div(classes: 'cd-meta-row', [
          AuthorityPill(c.decisionMode, compact: true),
          span(classes: 'cd-tag cd-fee-tag', [
            Component.text(c.actionStep.feeLabel),
          ]),
          for (final ch in c.actionStep.channels)
            span(classes: 'cd-tag', [
              IconSvg(ch.iconName, small: true),
              span([Component.text(ch.label)]),
            ]),
          a(href: c.actionStep.officialUrl, classes: 'cd-official-link', [
            const IconSvg('external', small: true),
            span([Component.text(officialLabel)]),
          ]),
        ]),
      ]),
    ]);
  }

  Component _buildProofDrawer({
    required JurisdictionConfig jurisdiction,
    required bool coverNotesEmpty,
    required String emailReportUrl,
    required String mismatchUrl,
  }) {
    return details(
      classes: 'cd-details',
      attributes: {'data-cd-print-open': 'true'},
      [
        const DetailsSummary(
          iconName: 'scale',
          label: 'Law, dates & official links',
        ),
        div(classes: 'cd-details-body', [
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
              ]),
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
                  href: '/bridges/#${evaluation.potentialBridges[i].bridgeId}',
                  [Component.text(evaluation.potentialBridges[i].toLabel)],
                ),
              ],
              const Component.text('.'),
            ]),
          p([
            strong([Component.text(jurisdiction.helplineHeading)]),
            const Component.text(' Call '),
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
              ' (TTY: dial 711), ${jurisdiction.helplineSmsNote}, or search ',
            ),
            a(href: jurisdiction.legalAidDirectoryUrl, [
              Component.text(jurisdiction.legalAidName),
            ]),
            const Component.text(' for free legal aid.'),
          ]),
          if (coverNotesEmpty)
            const div(classes: 'cd-tools-row cd-no-print', [
              button(
                type: ButtonType.button,
                classes: 'cd-btn cd-btn-secondary',
                attributes: {'data-cd-print': 'true'},
                [
                  IconSvg('printer', small: true),
                  span([Component.text('Print this pass')]),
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
              '. Never include personal or case details — verified fixes are logged publicly.',
            ),
          ]),
        ]),
      ],
    );
  }

  Component _buildPassFooter(JurisdictionConfig jurisdiction) {
    final helpChildren = switch ((
      workflow.domain == DomainId.courtsAndRecords,
      workflow.safetySensitive,
    )) {
      (true, _) => <Component>[
        const Component.text('Need legal help? '),
        a(href: jurisdiction.legalAidDirectoryUrl, [
          Component.text(jurisdiction.legalAidName),
        ]),
        const RawText(' &middot; Call '),
        a(href: 'tel:${jurisdiction.helplineShortPhone}', [
          Component.text(jurisdiction.helplineShortPhone),
        ]),
        const Component.text(' (interpreters)'),
      ],
      (false, true) => <Component>[
        const Component.text('Need legal help? '),
        a(href: jurisdiction.legalAidDirectoryUrl, [
          Component.text(jurisdiction.legalAidName),
        ]),
        const RawText(' &middot; Call '),
        a(href: 'tel:${jurisdiction.helplineShortPhone}', [
          Component.text(jurisdiction.helplineShortPhone),
        ]),
      ],
      (false, false) => <Component>[
        const Component.text('Need a person? Call '),
        a(href: 'tel:${jurisdiction.helplineShortPhone}', [
          Component.text(jurisdiction.helplineShortPhone),
        ]),
        const RawText(' (interpreters) &middot; '),
        a(href: jurisdiction.legalAidDirectoryUrl, [
          Component.text(jurisdiction.legalAidName),
        ]),
      ],
    };

    return div(classes: 'cd-pass-footer', [
      p(classes: 'cd-pass-help', helpChildren),
      p(classes: 'cd-pass-disclaimer', [
        Component.text('Checked ${formatHumanDate(workflow.lastVerified)}'),
        const RawText(' &middot; Not government or legal advice.'),
      ]),
    ]);
  }
}
