import 'package:civicdesk_core/civicdesk_core.dart';
import 'package:material_ui/material_ui.dart';

/// Immutable record of an answered triage question for WCAG 3.3.7 editable chips.
class AnsweredStep {
  const AnsweredStep({
    required this.questionIndex,
    required this.questionId,
    required this.optionValue,
    required this.optionLabel,
  });

  final int questionIndex;
  final String questionId;
  final String optionValue;
  final String optionLabel;
}

/// Pure MVVM ViewModel driving a 1-decision-per-screen triage workflow using
/// `packages/civicdesk_core` (`isQuestionVisible`, `maxRemainingSteps`, and
/// `evaluateWorkflow` with live America/Los_Angeles `resolveAsOfDate()`).
///
/// Holds all answers strictly in RAM (zero disk writes, zero PII persistence).
class TriageViewModel extends ChangeNotifier {
  TriageViewModel({
    required this.workflow,
    required this.bridgesById,
    String? asOfOverride,
    List<String> initialPathSegments = const [],
  }) : _asOf =
           asOfOverride ??
           resolveAsOfDate(
             jurisdiction: JurisdictionRegistry.resolve(workflow.jurisdiction),
           ) {
    for (final segment in initialPathSegments) {
      final state = currentQuestionState;
      if (state == null) break;
      TriageOption? matched;
      for (final opt in state.question.options) {
        if (opt.value == segment) {
          matched = opt;
          break;
        }
      }
      if (matched == null) break;
      _history.add(
        AnsweredStep(
          questionIndex: state.questionIndex,
          questionId: state.question.id,
          optionValue: matched.value,
          optionLabel: matched.label,
        ),
      );
    }
  }

  final RuleWorkflow workflow;
  final Map<String, LegalBridge> bridgesById;
  final String _asOf;

  final List<AnsweredStep> _history = [];

  String get asOf => _asOf;
  List<AnsweredStep> get history => List.unmodifiable(_history);

  Map<String, String> get answers => {
    for (final step in _history) step.questionId: step.optionValue,
  };

  /// Returns the next unanswered visible question, or `null` when ready to show
  /// the Layer 1 Action Pass.
  ({
    TriageQuestion question,
    int questionIndex,
    int stepNumber,
    int totalSteps,
  })?
  get currentQuestionState {
    final questions = workflow.triageQuestions;
    final startIdx = _history.isEmpty ? 0 : _history.last.questionIndex + 1;
    final currentAnswers = answers;

    var idx = startIdx;
    while (idx < questions.length &&
        !isQuestionVisible(questions[idx], currentAnswers)) {
      idx++;
    }
    if (idx >= questions.length) return null;

    final remaining = maxRemainingSteps(questions, idx, currentAnswers);
    return (
      question: questions[idx],
      questionIndex: idx,
      stepNumber: _history.length + 1,
      totalSteps: _history.length + remaining,
    );
  }

  bool get isComplete => currentQuestionState == null;

  EvaluationResult? get evaluation {
    if (!isComplete) return null;
    return evaluateWorkflow(workflow, answers, _asOf, bridgesById);
  }

  void selectOption(TriageOption option) {
    final state = currentQuestionState;
    if (state == null) return;
    _history.add(
      AnsweredStep(
        questionIndex: state.questionIndex,
        questionId: state.question.id,
        optionValue: option.value,
        optionLabel: option.label,
      ),
    );
    notifyListeners();
  }

  /// Steps back one decision. Returns `true` if handled within triage, or
  /// `false` if already at the first question (caller should return to Topics).
  bool stepBack() {
    if (_history.isEmpty) return false;
    _history.removeLast();
    notifyListeners();
    return true;
  }

  /// Jumps back to edit a specific prior answer chip (WCAG 3.3.7).
  void rewindToStep(int historyIndex) {
    if (historyIndex < 0 || historyIndex >= _history.length) return;
    _history.removeRange(historyIndex, _history.length);
    notifyListeners();
  }

  void reset() {
    if (_history.isEmpty) return;
    _history.clear();
    notifyListeners();
  }
}
