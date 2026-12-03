import 'bridge.dart';
import 'enums.dart';
import 'rule.dart';

class const EvaluationResult({
  required final String workflowId,
  required final String asOf,
  required final bool safetySensitive,
  required final List<RuleCriterion> matchedCriteria,
  required final List<String> matchedCriteriaIds,
  required final List<DecisionMode> decisionModes,
  required final List<DecisionMode> stepDecisionModes,
  required final DecisionMode primaryDecisionMode,
  required final List<RuleClock> clocks,
  required final List<ProofChip> proofRequired,
  required final List<List<ProofChip>> proofChoiceGroups,
  required final List<String> oververificationWarnings,
  required final List<String> ruleGuardrails,
  required final List<StructuredFee> fees,
  required final List<LegalBridge> unlockedBridges,
  required final List<String> unlockedBridgeIds,
  required final List<LegalBridge> potentialBridges,
  required final List<String> potentialBridgeIds,
  final bool hasConfirmedBenefitLetter = false,
});

class const ReachableLeaf({
  required final List<String> pathSegments,
  required final Map<String, String> answers,
  required final List<String> optionLabels,
  required final EvaluationResult evaluation,
});
