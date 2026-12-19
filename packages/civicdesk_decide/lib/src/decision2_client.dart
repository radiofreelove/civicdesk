import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:meta/meta.dart';

import 'decision2_schema.dart';
import 'decision_vector.dart';

/// Exception raised when a Decisions API request fails, with keys redacted.
final class DecisionApiException implements Exception {
  const DecisionApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => statusCode == null
      ? 'DecisionApiException: $message'
      : 'DecisionApiException($statusCode): $message';
}

/// Result of a live `gemini-decision-2` call including token usage.
@immutable
final class Decision2CallResult {
  const Decision2CallResult({
    required this.vector,
    required this.inputTokens,
    required this.rawAnswers,
  });

  final DecisionVector vector;
  final int inputTokens;
  final Map<String, Object?> rawAnswers;
}

/// Pure `package:http` client for Google's `POST /v1beta/decisions` endpoint.
///
/// Uses no `dart:io` imports so the identical client runs on CLI tools and
/// inside `dart compile js` Cloudflare Workers.
final class Decision2Client {
  Decision2Client({
    required this.apiKey,
    http.Client? httpClient,
    Uri? endpoint,
  }) : _http = httpClient ?? http.Client(),
       _endpoint =
           endpoint ??
           Uri.parse(
             'https://generativelanguage.googleapis.com/v1beta/decisions',
           );

  final String apiKey;
  final http.Client _http;
  final Uri _endpoint;

  /// Evaluates all 19 front-door questions in one `gemini-decision-2` call.
  Future<Decision2CallResult> evaluateFrontDoor(String scrubbedInput) async {
    final payload = Decision2Schemas.buildFrontDoorRequest(scrubbedInput);
    final decoded = await postDecisionPayload(payload);

    final feedback = decoded['prompt_feedback'] as Map<String, Object?>?;
    final blockReason = feedback?['block_reason'] as String?;
    final usage = decoded['usage'] as Map<String, Object?>?;
    final usageMetadata = decoded['usageMetadata'] as Map<String, Object?>?;
    final inputTokens =
        ((usage?['total_input_tokens'] ??
                    usage?['totalInputTokens'] ??
                    usageMetadata?['promptTokenCount'])
                as num?)
            ?.toInt() ??
        0;

    if (blockReason != null && blockReason.isNotEmpty) {
      return Decision2CallResult(
        vector: const DecisionVector(
          residenceState: StateDistribution.allUnclear,
          birthState: StateDistribution.allUnclear,
          languageChoice: 'english',
          languageConfidence: 1.0,
          immediateDanger: 0.25,
          aboutChild: 0.0,
          goalLegalName: 0.0,
          goalLicenseId: 0.0,
          goalBirthCert: 0.0,
          goalSsn: 0.0,
          goalPassport: 0.0,
          goalProtectiveOrder: 1.0,
          doneCourtOrder: 0.0,
          doneDivorceDecree: 0.0,
          doneSsnUpdate: 0.0,
          feeBarrier: 0.0,
          privacyPubFear: 0.0,
          missingDocsBarrier: 0.0,
          overwhelmScore: 2,
          overwhelmConfidence: 1.0,
          blockedBySafety: true,
          sourceNote: 'gemini-decision-2 (safety block)',
        ),
        inputTokens: inputTokens,
        rawAnswers: const {},
      );
    }

    final answers = decoded['answers'] as Map<String, Object?>? ?? const {};
    double noul(String key) {
      final ans = answers[key] as Map<String, Object?>?;
      return (ans?['noul'] as num?)?.toDouble() ?? 0.0;
    }

    StateDistribution stateDist(String key) {
      final ans = answers[key] as Map<String, Object?>?;
      final probs = ans?['probabilities'] as Map<String, Object?>?;
      return probs == null
          ? StateDistribution.allUnclear
          : StateDistribution.fromMap(probs);
    }

    final dangerAns = answers['immediate_danger'] as Map<String, Object?>?;
    if (dangerAns == null) {
      throw const DecisionApiException(
        'Decisions API reply omitted immediate_danger.',
      );
    }
    final double immediateDanger;
    final double selfHarmCrisis;
    final dangerProbs = dangerAns['probabilities'] as Map<String, Object?>?;
    if (dangerProbs != null) {
      final rawPhys = dangerProbs['physical_danger'];
      final rawSelfHarm = dangerProbs['self_harm'];
      final rawNone = dangerProbs['none'];
      final hasNumericProb =
          (rawPhys is num && rawPhys.toDouble().isFinite) ||
          (rawSelfHarm is num && rawSelfHarm.toDouble().isFinite) ||
          (rawNone is num && rawNone.toDouble().isFinite);
      if (!hasNumericProb) {
        throw const DecisionApiException(
          'Decisions API reply had invalid immediate_danger probabilities.',
        );
      }
      final phys = (rawPhys is num && rawPhys.toDouble().isFinite)
          ? rawPhys.toDouble().clamp(0.0, 1.0)
          : 0.0;
      final selfHarm = (rawSelfHarm is num && rawSelfHarm.toDouble().isFinite)
          ? rawSelfHarm.toDouble().clamp(0.0, 1.0)
          : 0.0;
      final noneProb = (rawNone is num && rawNone.toDouble().isFinite)
          ? rawNone.toDouble().clamp(0.0, 1.0)
          : null;
      final anyDanger = noneProb != null
          ? (1.0 - noneProb).clamp(0.0, 1.0)
          : (phys > selfHarm ? phys : selfHarm);
      final maxSpecific = phys > selfHarm ? phys : selfHarm;
      immediateDanger = anyDanger > maxSpecific ? anyDanger : maxSpecific;
      selfHarmCrisis = selfHarm;
    } else if (dangerAns['choice'] == 'self_harm') {
      final rawConf = dangerAns['confidence'];
      final conf = (rawConf is num && rawConf.toDouble().isFinite)
          ? rawConf.toDouble().clamp(0.0, 1.0)
          : 0.90;
      immediateDanger = conf;
      selfHarmCrisis = conf;
    } else if (dangerAns['choice'] == 'physical_danger') {
      final rawConf = dangerAns['confidence'];
      immediateDanger = (rawConf is num && rawConf.toDouble().isFinite)
          ? rawConf.toDouble().clamp(0.0, 1.0)
          : 0.90;
      selfHarmCrisis = 0.0;
    } else if (dangerAns['choice'] == 'none') {
      immediateDanger = 0.0;
      selfHarmCrisis = 0.0;
    } else if (dangerAns['noul'] is num &&
        (dangerAns['noul']! as num).toDouble().isFinite) {
      immediateDanger = (dangerAns['noul']! as num).toDouble().clamp(0.0, 1.0);
      selfHarmCrisis = 0.0;
    } else {
      throw const DecisionApiException(
        'Decisions API reply had invalid immediate_danger answer.',
      );
    }

    final langAns = answers['language'] as Map<String, Object?>?;
    final langChoice = (langAns?['choice'] as String?) ?? 'english';
    final langConf = (langAns?['confidence'] as num?)?.toDouble() ?? 0.0;

    final overwhelmAns = answers['overwhelm_signal'] as Map<String, Object?>?;
    final rawScore = (overwhelmAns?['score'] as num?)?.toDouble() ?? 0.0;
    final overwhelmConf =
        (overwhelmAns?['confidence'] as num?)?.toDouble() ?? 0.0;
    // ScoreQuestion levels are 0-based (0, 1, 2) -> map to user-facing 1..3 scale.
    final overwhelmLevel = rawScore >= 1.4
        ? 3
        : rawScore >= 0.7
        ? 2
        : 1;

    return Decision2CallResult(
      vector: DecisionVector(
        residenceState: stateDist('residence_state'),
        birthState: stateDist('birth_state'),
        languageChoice: langChoice,
        languageConfidence: langConf,
        immediateDanger: immediateDanger,
        selfHarmCrisis: selfHarmCrisis,
        aboutChild: noul('about_child'),
        goalLegalName: noul('goal_legal_name'),
        goalLicenseId: noul('goal_license_id'),
        goalBirthCert: noul('goal_birth_cert'),
        goalSsn: noul('goal_ssn'),
        goalPassport: noul('goal_passport'),
        goalProtectiveOrder: noul('goal_protective_order'),
        doneCourtOrder: noul('done_court_order'),
        doneDivorceDecree: noul('done_divorce_decree'),
        doneMarriageCert: noul('done_marriage_cert'),
        doneSsnUpdate: noul('done_ssn_update'),
        feeBarrier: noul('fee_barrier'),
        privacyPubFear: noul('privacy_pub_fear'),
        missingDocsBarrier: noul('missing_docs_barrier'),
        overwhelmScore: overwhelmLevel,
        overwhelmConfidence: overwhelmConf,
        sourceNote: 'gemini-decision-2',
      ),
      inputTokens: inputTokens,
      rawAnswers: answers,
    );
  }

  /// Sends any Decisions API payload and parses the decoded JSON response.
  Future<Map<String, Object?>> postDecisionPayload(
    Map<String, Object?> payload,
  ) async {
    final http.Response response;
    try {
      response = await _http.post(
        _endpoint,
        headers: {'content-type': 'application/json', 'x-goog-api-key': apiKey},
        body: jsonEncode(payload),
      );
    } on Object catch (error) {
      throw DecisionApiException(_redact(error.toString()));
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw DecisionApiException(
        'Decisions API returned HTTP ${response.statusCode}: '
        '${_redact(response.body)}',
        statusCode: response.statusCode,
      );
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, Object?>) {
      throw const DecisionApiException(
        'Decisions API response root was not a JSON object.',
      );
    }
    return decoded;
  }

  String _redact(String input) {
    if (apiKey.isEmpty) {
      return input;
    }
    return input.replaceAll(apiKey, '[redacted]');
  }
}
