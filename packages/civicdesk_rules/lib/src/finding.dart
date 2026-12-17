import 'package:meta/meta.dart';

/// A single deterministic rule violation on a route card, prose field, or HTML fragment.
@immutable
final class RuleFinding {
  const RuleFinding({
    required this.ruleId,
    required this.field,
    required this.message,
    this.suggestion,
  });

  final String ruleId;
  final String field;
  final String message;
  final String? suggestion;

  String format() {
    final hint = suggestion == null ? '' : ' Suggestion: $suggestion';
    return '[$ruleId] ($field) $message$hint';
  }
}
