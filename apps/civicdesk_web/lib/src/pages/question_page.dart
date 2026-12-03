import 'package:civicdesk_core/civicdesk_core.dart';
import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../components/civic_layout.dart';
import '../components/icon_svg.dart';
import '../components/web_helpers.dart';

/// Layer 0 single-decision question screen (<= 60 visible words, heading <= 12w).
class QuestionPage extends StatelessComponent {
  const QuestionPage({
    required this.workflow,
    required this.question,
    required this.stepNumber,
    required this.totalSteps,
    required this.backHref,
    required this.optionHrefs,
    required this.routePath,
    required this.assets,
    super.key,
  });

  final RuleWorkflow workflow;
  final TriageQuestion question;
  final int stepNumber;
  final int totalSteps;
  final String backHref;
  final Map<String, String> optionHrefs;
  final String routePath;
  final AssetPaths assets;

  @override
  Component build(BuildContext context) {
    final jurisdiction = JurisdictionRegistry.resolve(workflow.jurisdiction);
    final backLabel = stepNumber == 1 ? jurisdiction.allTopicsLabel : 'Back';

    return CivicLayout(
      title: '${workflow.shortTitle} — Step $stepNumber of $totalSteps',
      description:
          '${workflow.title}: ${workflow.summaryLine} Free. Nothing you enter is saved.',
      safetySensitive: workflow.safetySensitive,
      surface: 'question',
      routePath: routePath,
      assets: assets,
      jurisdiction: jurisdiction,
      children: [
        div(classes: 'cd-step-meta', [
          div(classes: 'cd-step-actions', [
            a(href: backHref, classes: 'cd-back-link', [
              const IconSvg('arrow_left', small: true),
              span([Component.text(backLabel)]),
            ]),
            if (stepNumber > 1)
              a(href: '/${workflow.slug}/', classes: 'cd-chip-reset', const [
                Component.text('Start over'),
              ]),
          ]),
          if (totalSteps > 1)
            span(classes: 'cd-step-badge', [
              span(
                classes: 'cd-step-dots',
                attributes: {'aria-hidden': 'true'},
                [
                  for (var i = 0; i < totalSteps; i++)
                    span(
                      classes: i < stepNumber
                          ? 'cd-step-dot is-active'
                          : 'cd-step-dot',
                      const [],
                    ),
                ],
              ),
              span([Component.text('Step $stepNumber of $totalSteps')]),
            ])
          else
            const span(classes: 'cd-step-badge', [Component.text('1 step')]),
        ]),
        h1([Component.text(question.prompt)]),
        div(classes: 'cd-tile-grid', [
          for (final opt in question.options)
            a(href: optionHrefs[opt.value] ?? '/', classes: 'cd-tile', [
              span(classes: 'cd-tile-icon', [IconSvg(opt.icon.wireValue)]),
              span(classes: 'cd-tile-body', [
                span(classes: 'cd-tile-title', [Component.text(opt.label)]),
                if (opt.cue case final cue?)
                  span(classes: 'cd-tile-cue', [Component.text(cue)]),
              ]),
              const span(classes: 'cd-tile-arrow', [
                IconSvg('arrow_right', small: true),
              ]),
            ]),
        ]),
      ],
    );
  }
}
