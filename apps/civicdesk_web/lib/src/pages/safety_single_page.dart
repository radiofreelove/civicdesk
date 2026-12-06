import 'dart:convert';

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
    this.stateRoutes = StateRoutePaths.singleStateRoot,
    super.key,
  });

  final RuleWorkflow workflow;
  final List<SafetyPassBranch> passes;
  final String routePath;
  final AssetPaths assets;
  final StateRoutePaths stateRoutes;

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
        canonicalPath: routePath,
        assets: assets,
        workflowId: workflow.workflowId,
        jurisdiction: jurisdiction,
        stateRoutes: stateRoutes,
        children: [
          ?supportBar,
          ActionPassBlock(
            workflow: workflow,
            evaluation: passes.first.evaluation,
            chips: const [],
            passId: passes.first.passId,
            standalone: true,
            routePath: routePath,
            forms: passes.first.forms,
            stateRoutes: stateRoutes,
            showBackToTopics: true,
          ),
        ],
      );
    }

    final questionSpec = _encodeQuestionSpec(workflow.triageQuestions);
    final groupAttrs = <String, String>{
      'data-cd-branch-group': 'true',
      'data-cd-questions': ?questionSpec,
    };

    return CivicLayout(
      title: workflow.shortTitle,
      description: description,
      safetySensitive: true,
      surface: 'reference',
      routePath: routePath,
      canonicalPath: routePath,
      assets: assets,
      workflowId: workflow.workflowId,
      jurisdiction: jurisdiction,
      stateRoutes: stateRoutes,
      children: [
        div(classes: 'cd-step-meta cd-no-print', [
          a(href: stateRoutes.topicsHref, classes: 'cd-back-link', [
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
        div(classes: 'cd-card-stack cd-branch-group', attributes: groupAttrs, [
          for (var idx = 0; idx < passes.length; idx++)
            details(
              classes: 'cd-details cd-branch-details',
              open: idx == 0,
              attributes: {
                'name': 'cd-safety-branch',
                'data-cd-branch-item': '$idx',
                'data-branch-label': passes[idx].summaryLabel,
                if (passes[idx].answers.isNotEmpty)
                  'data-branch-answers': jsonEncode(passes[idx].answers),
              },
              [
                DetailsSummary(
                  iconName: workflow.icon.wireValue,
                  label: passes[idx].summaryLabel,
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
                    sectionLabel: passes[idx].headingLabel,
                    ariaLabel: passes[idx].summaryLabel,
                    scenarioChips: passes[idx].scenarioChips,
                    forms: passes[idx].forms,
                    stateRoutes: stateRoutes,
                  ),
                ]),
              ],
            ),
        ]),
      ],
    );
  }

  String? _encodeQuestionSpec(List<TriageQuestion> questions) {
    if (questions.isEmpty) return null;
    final payload = <Map<String, Object?>>[];
    for (var i = 0; i < questions.length; i++) {
      final q = questions[i];
      Map<String, List<String>>? visibleWhen;
      if (q.showIf != null && i > 0) {
        for (final prev in questions.take(i)) {
          final matchingValues = <String>[
            for (final opt in prev.options)
              if (isQuestionVisible(q, {prev.id: opt.value})) opt.value,
          ];
          if (matchingValues.isNotEmpty &&
              matchingValues.length < prev.options.length) {
            visibleWhen = {prev.id: matchingValues};
            break;
          }
        }
      }
      payload.add({
        'id': q.id,
        'prompt': q.prompt,
        'scopeNote': ?q.scopeNote?.text,
        'hiddenNote': ?q.hiddenNote,
        'visibleWhen': ?visibleWhen,
        'options': [
          for (final opt in q.options) {'value': opt.value, 'label': opt.label},
        ],
      });
    }
    return jsonEncode(payload);
  }
}
