import 'package:civicdesk_core/civicdesk_core.dart';
import 'package:jaspr/jaspr.dart';

import '../components/action_pass.dart';
import '../components/civic_layout.dart';
import '../components/web_helpers.dart';

/// Standalone Layer 1 Action Pass route.
class ActionPassPage extends StatelessComponent {
  const ActionPassPage({
    required this.workflow,
    required this.evaluation,
    required this.chips,
    required this.passId,
    required this.routePath,
    required this.assets,
    this.stateRoutes = StateRoutePaths.singleStateRoot,
    this.forms = const [],
    this.showBackToTopics = false,
    super.key,
  });

  final RuleWorkflow workflow;
  final EvaluationResult evaluation;
  final List<AnswerChip> chips;
  final String passId;
  final String routePath;
  final AssetPaths assets;
  final StateRoutePaths stateRoutes;
  final List<FormDefinition> forms;
  final bool showBackToTopics;

  @override
  Component build(BuildContext context) {
    final jurisdiction = JurisdictionRegistry.resolve(workflow.jurisdiction);
    final chipSummary = chips.isNotEmpty
        ? ' (${chips.map((c) => c.label).join(', ')})'
        : '';
    final description =
        '${workflow.title}$chipSummary: see your deadlines, required proof, and printable cover slip. Free. Nothing you enter is saved.';

    return CivicLayout(
      title: '${workflow.shortTitle}: Action Pass',
      description: description,
      safetySensitive: workflow.safetySensitive,
      surface: 'action-pass',
      routePath: routePath,
      canonicalPath: routePath,
      assets: assets,
      workflowId: workflow.workflowId,
      jurisdiction: jurisdiction,
      stateRoutes: stateRoutes,
      children: [
        ActionPassBlock(
          workflow: workflow,
          evaluation: evaluation,
          chips: chips,
          passId: passId,
          standalone: true,
          routePath: routePath,
          forms: forms,
          stateRoutes: stateRoutes,
          showBackToTopics: showBackToTopics,
        ),
      ],
    );
  }
}
