import 'dart:convert';

import 'package:meta/meta.dart';

/// Pricing and budget limits parsed from `config/gemini_models.json`.
///
/// All money amounts are integer micro-dollars (`1 USD = 1_000_000` micros).
@immutable
final class SpendConfig {
  const SpendConfig({
    required this.decisionInputMicrosPerMillion,
    required this.decisionOutputMicrosPerMillion,
    required this.draftInputMicrosPerMillion,
    required this.draftOutputMicrosPerMillion,
    required this.dailyFrontDoorCapMicros,
    required this.monthlySoftFallbackMicros,
    required this.monthlyHardStopMicros,
    required this.googleProjectCapMicros,
  });

  factory SpendConfig.fromJson(Map<String, Object?> json) {
    final models = json['models'] as Map<String, Object?>;
    final dec = models['gemini-decision-2'] as Map<String, Object?>;
    final draft = models['gemini-3.5-flash-lite'] as Map<String, Object?>;
    final caps = json['caps_micros'] as Map<String, Object?>;
    return SpendConfig(
      decisionInputMicrosPerMillion: (dec['input_micros_per_million'] as num)
          .toInt(),
      decisionOutputMicrosPerMillion: (dec['output_micros_per_million'] as num)
          .toInt(),
      draftInputMicrosPerMillion: (draft['input_micros_per_million'] as num)
          .toInt(),
      draftOutputMicrosPerMillion: (draft['output_micros_per_million'] as num)
          .toInt(),
      dailyFrontDoorCapMicros: (caps['daily_front_door_micros'] as num).toInt(),
      monthlySoftFallbackMicros: (caps['monthly_soft_fallback_micros'] as num)
          .toInt(),
      monthlyHardStopMicros: (caps['monthly_hard_stop_micros'] as num).toInt(),
      googleProjectCapMicros: (caps['google_project_cap_micros'] as num)
          .toInt(),
    );
  }

  /// Default verified Dec 2026 pricing and caps ($3 fallback, $4 hard stop, $5 Google cap).
  static const SpendConfig defaults = SpendConfig(
    decisionInputMicrosPerMillion: 100000,
    decisionOutputMicrosPerMillion: 0,
    draftInputMicrosPerMillion: 300000,
    draftOutputMicrosPerMillion: 2500000,
    dailyFrontDoorCapMicros: 250000,
    monthlySoftFallbackMicros: 3000000,
    monthlyHardStopMicros: 4000000,
    googleProjectCapMicros: 5000000,
  );

  final int decisionInputMicrosPerMillion;
  final int decisionOutputMicrosPerMillion;
  final int draftInputMicrosPerMillion;
  final int draftOutputMicrosPerMillion;
  final int dailyFrontDoorCapMicros;
  final int monthlySoftFallbackMicros;
  final int monthlyHardStopMicros;
  final int googleProjectCapMicros;
}

/// Purpose of a Gemini API call, controlling which budget threshold applies.
enum CallPurpose { frontDoorAsk, backOfficeWatch }

/// Decision returned by [SpendGuard.check].
enum GuardStatus { allow, fallbackToMatcher, hardStop }

@immutable
final class GuardVerdict {
  const GuardVerdict({
    required this.status,
    required this.estimatedMicros,
    required this.reason,
  });

  final GuardStatus status;
  final int estimatedMicros;
  final String reason;

  bool get allowed => status == GuardStatus.allow;
}

/// Integer micro-dollar spend estimator and circuit breaker.
final class SpendGuard {
  const SpendGuard({this.config = SpendConfig.defaults});

  final SpendConfig config;

  /// Conservative pre-flight input token estimate: 1 token per 3 UTF-8 bytes.
  static int estimateWorstCaseTokens(String payload) {
    final byteLen = utf8.encode(payload).length;
    return (byteLen + 2) ~/ 3;
  }

  /// Exact integer ceiling cost in micro-dollars for a Decision 2 request.
  int estimateDecisionCostMicros({required int inputTokens}) {
    return (inputTokens * config.decisionInputMicrosPerMillion + 999999) ~/
        1000000;
  }

  /// Checks daily and monthly spend totals before dispatching a Gemini call.
  GuardVerdict check({
    required CallPurpose purpose,
    required int monthSpentMicros,
    required int daySpentMicros,
    required int estimatedCallMicros,
  }) {
    if (monthSpentMicros + estimatedCallMicros > config.monthlyHardStopMicros) {
      return GuardVerdict(
        status: GuardStatus.hardStop,
        estimatedMicros: estimatedCallMicros,
        reason: 'Monthly hard stop reached.',
      );
    }

    if (purpose == CallPurpose.frontDoorAsk) {
      if (monthSpentMicros + estimatedCallMicros >
          config.monthlySoftFallbackMicros) {
        return GuardVerdict(
          status: GuardStatus.fallbackToMatcher,
          estimatedMicros: estimatedCallMicros,
          reason: 'Monthly soft limit reached; using plain Dart matcher.',
        );
      }
      if (daySpentMicros + estimatedCallMicros >
          config.dailyFrontDoorCapMicros) {
        return GuardVerdict(
          status: GuardStatus.fallbackToMatcher,
          estimatedMicros: estimatedCallMicros,
          reason: 'Daily front-door share reached; using plain Dart matcher.',
        );
      }
    }

    return GuardVerdict(
      status: GuardStatus.allow,
      estimatedMicros: estimatedCallMicros,
      reason: 'Within spend limits.',
    );
  }
}
