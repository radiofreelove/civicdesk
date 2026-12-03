import 'package:civicdesk_core/civicdesk_core.dart';
import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../components/action_pass.dart';
import '../components/civic_layout.dart';
import '../components/icon_svg.dart';
import '../components/web_helpers.dart';

/// Single-URL safety-sensitive page (`/or/lease-options/`, `/or/id-records/`)
/// with zero URL query-string state so tapped options never enter browser history.
class SafetySinglePage extends StatelessComponent {
  const SafetySinglePage({
    required this.workflow,
    required this.passes,
    required this.routePath,
    required this.assets,
    super.key,
  });

  final RuleWorkflow workflow;
  final List<SafetyPassBranch> passes;
  final String routePath;
  final AssetPaths assets;

  @override
  Component build(BuildContext context) {
    final jurisdiction = JurisdictionRegistry.resolve(workflow.jurisdiction);
    final description =
        '${workflow.title}: ${workflow.summaryLine} Free. Nothing you enter is saved.';

    final supportBar = switch (workflow.supportLine) {
      final line? => div(classes: 'cd-support-bar', [
        strong([Component.text('${line.label}:')]),
        a(href: line.phoneHref, classes: 'cd-support-link', [
          const IconSvg('phone', small: true),
          span([Component.text(nonBreakingHyphens(line.phoneDisplay))]),
        ]),
        if (line.textNote case final note?) span([Component.text(note)]),
      ]),
      null => null,
    };

    if (passes.length == 1) {
      return CivicLayout(
        title: workflow.shortTitle,
        description: description,
        safetySensitive: true,
        surface: 'action-pass',
        routePath: routePath,
        assets: assets,
        jurisdiction: jurisdiction,
        children: [
          ?supportBar,
          ActionPassBlock(
            workflow: workflow,
            evaluation: passes.first.evaluation,
            chips: const [],
            passId: passes.first.passId,
            standalone: true,
            routePath: routePath,
            showBackToTopics: true,
          ),
        ],
      );
    }

    return CivicLayout(
      title: workflow.shortTitle,
      description: description,
      safetySensitive: true,
      surface: 'reference',
      routePath: routePath,
      assets: assets,
      jurisdiction: jurisdiction,
      children: [
        div(classes: 'cd-step-meta cd-no-print', [
          a(href: '/', classes: 'cd-back-link', [
            const IconSvg('arrow_left', small: true),
            span([Component.text(jurisdiction.allTopicsLabel)]),
          ]),
        ]),
        h1([Component.text(workflow.shortTitle)]),
        const p(classes: 'cd-lead', [
          strong([Component.text('Privacy note:')]),
          Component.text(
            ' Options stay on this one page so what you tap never enters your browser history.',
          ),
        ]),
        ?supportBar,
        div(
          classes: 'cd-card-stack cd-branch-group',
          attributes: {'data-cd-branch-group': 'true'},
          [
            for (var idx = 0; idx < passes.length; idx++)
              details(
                classes: 'cd-details cd-branch-details',
                open: idx == 0,
                attributes: {
                  'data-cd-branch-item': '$idx',
                  'data-branch-label': passes[idx].label,
                },
                [
                  DetailsSummary(
                    iconName: workflow.icon.wireValue,
                    label: passes[idx].label,
                  ),
                  div(classes: 'cd-details-body', [
                    ActionPassBlock(
                      workflow: workflow,
                      evaluation: passes[idx].evaluation,
                      chips: const [],
                      headingLevel: 2,
                      passId: passes[idx].passId,
                      standalone: false,
                      routePath: routePath,
                      sectionLabel: passes[idx].label,
                    ),
                  ]),
                ],
              ),
          ],
        ),
      ],
    );
  }
}
