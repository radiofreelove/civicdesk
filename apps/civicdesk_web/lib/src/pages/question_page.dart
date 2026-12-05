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
    this.showStepIndicator = true,
    required this.backHref,
    required this.optionHrefs,
    required this.routePath,
    required this.assets,
    this.stateRoutes = StateRoutePaths.singleStateRoot,
    super.key,
  });

  final RuleWorkflow workflow;
  final TriageQuestion question;
  final int stepNumber;
  final int totalSteps;
  final bool showStepIndicator;
  final String backHref;
  final Map<String, String> optionHrefs;
  final String routePath;
  final AssetPaths assets;
  final StateRoutePaths stateRoutes;

  @override
  Component build(BuildContext context) {
    final jurisdiction = JurisdictionRegistry.resolve(workflow.jurisdiction);
    final backLabel = stepNumber == 1 ? jurisdiction.allTopicsLabel : 'Back';
    final showStep = showStepIndicator && totalSteps > 1;
    final pageTitle = showStep
        ? '${workflow.shortTitle}: Question $stepNumber of $totalSteps'
        : workflow.shortTitle;

    return CivicLayout(
      title: pageTitle,
      description:
          '${workflow.title}: ${workflow.summaryLine} Free. Nothing you enter is saved.',
      safetySensitive: workflow.safetySensitive,
      surface: 'question',
      routePath: routePath,
      canonicalPath: routePath,
      assets: assets,
      workflowId: workflow.workflowId,
      jurisdiction: jurisdiction,
      stateRoutes: stateRoutes,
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
        ]),
        h1([Component.text(question.prompt)]),
        if (showStep)
          p(classes: 'cd-step-progress', [
            Component.text('Question $stepNumber of $totalSteps'),
          ]),
        if (question.scopeNote case final note?)
          p(classes: 'cd-scope-note', [
            Component.text(note.text),
            if (note.url case final url?) ...[
              const Component.text(' '),
              a(href: url, [Component.text(note.linkLabel ?? 'Official link')]),
              const Component.text('.'),
            ],
          ]),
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
