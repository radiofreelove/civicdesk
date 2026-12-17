import 'dart:convert';

import 'package:civicdesk_decide/civicdesk_decide.dart';
import 'package:civicdesk_model/civicdesk_model.dart';
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;

/// Drift finding reported by the weekly Watch CLI.
final class WatchFlag {
  const WatchFlag({
    required this.cardId,
    required this.sourceUrl,
    required this.reason,
    required this.newSha256,
  });

  final String cardId;
  final String sourceUrl;
  final String reason;
  final String newSha256;
}

/// Evaluates whether official sources changed and runs Decision 2 card assertions.
final class WatchRunner {
  WatchRunner({
    http.Client? httpClient,
    this.decisionClient,
    this.guard = const SpendGuard(),
  }) : _http = httpClient ?? http.Client();

  final http.Client _http;
  final Decision2Client? decisionClient;
  final SpendGuard guard;

  /// Computes a normalized SHA-256 fingerprint for HTML or extracted text.
  static String fingerprintText(String raw) {
    final normalized = raw.replaceAll(RegExp(r'\s+'), ' ').trim();
    return sha256.convert(utf8.encode(normalized)).toString();
  }

  /// Checks a single [card] against fetched or supplied [sourceContentsByUrl].
  Future<List<WatchFlag>> checkCard({
    required RouteCard card,
    required bool dryRun,
    Map<String, String>? sourceContentsByUrl,
    int monthSpentMicros = 0,
  }) async {
    final flags = <WatchFlag>[];

    for (final source in card.sources) {
      final String rawBody;
      if (sourceContentsByUrl != null &&
          sourceContentsByUrl.containsKey(source.url)) {
        rawBody = sourceContentsByUrl[source.url]!;
      } else if (dryRun) {
        continue;
      } else {
        final resp = await _http.get(Uri.parse(source.url));
        if (resp.statusCode >= 400) {
          flags.add(
            WatchFlag(
              cardId: card.id,
              sourceUrl: source.url,
              reason: 'Official URL returned HTTP ${resp.statusCode}.',
              newSha256: '',
            ),
          );
          continue;
        }
        rawBody = resp.body;
      }

      final digest = fingerprintText(rawBody);
      if (source.lastCheckedSha256 != null &&
          source.lastCheckedSha256 == digest) {
        continue;
      }

      if (dryRun || decisionClient == null) {
        flags.add(
          WatchFlag(
            cardId: card.id,
            sourceUrl: source.url,
            reason: 'Source fingerprint changed (dry run; AI check skipped).',
            newSha256: digest,
          ),
        );
        continue;
      }

      final req = Decision2Schemas.buildBackOfficeCardWatchRequest(
        card: card,
        sourceInput: _stripHtml(rawBody).sliceMax(24000),
      );
      final tokens = SpendGuard.estimateWorstCaseTokens(jsonEncode(req));
      final estMicros = guard.estimateDecisionCostMicros(inputTokens: tokens);
      final verdict = guard.check(
        purpose: CallPurpose.backOfficeWatch,
        monthSpentMicros: monthSpentMicros,
        daySpentMicros: 0,
        estimatedCallMicros: estMicros,
      );
      if (!verdict.allowed) {
        flags.add(
          WatchFlag(
            cardId: card.id,
            sourceUrl: source.url,
            reason: 'Skipped Decision 2 verification: ${verdict.reason}',
            newSha256: digest,
          ),
        );
        continue;
      }

      final response = await decisionClient!.postDecisionPayload(req);
      final answers = response['answers'] as Map<String, Object?>? ?? const {};
      final mat = answers['material_change'] as Map<String, Object?>?;
      final matScore = (mat?['score'] as num?)?.toDouble() ?? 0.0;

      final brokenAssertions = <String>[];
      for (final assertion in card.assertions) {
        final ans = answers['assert_${assertion.id}'] as Map<String, Object?>?;
        final noul = (ans?['noul'] as num?)?.toDouble() ?? 0.5;
        final matches = assertion.expectedAnswer
            ? noul >= assertion.minConfidence
            : (1.0 - noul) >= assertion.minConfidence;
        if (!matches) {
          brokenAssertions.add(
            '${assertion.id} (noul=${noul.toStringAsFixed(2)})',
          );
        }
      }

      if (matScore >= 2.5 || brokenAssertions.isNotEmpty) {
        flags.add(
          WatchFlag(
            cardId: card.id,
            sourceUrl: source.url,
            reason:
                'Material change score=${matScore.toStringAsFixed(2)}; '
                'broken assertions: ${brokenAssertions.isEmpty ? 'none' : brokenAssertions.join(', ')}.',
            newSha256: digest,
          ),
        );
      }
    }

    return flags;
  }

  static String _stripHtml(String html) {
    return html
        .replaceAll(
          RegExp(r'<script[^>]*>[\s\S]*?</script>', caseSensitive: false),
          ' ',
        )
        .replaceAll(
          RegExp(r'<style[^>]*>[\s\S]*?</style>', caseSensitive: false),
          ' ',
        )
        .replaceAll(RegExp(r'<[^>]+>'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }
}

extension on String {
  String sliceMax(int max) => length <= max ? this : substring(0, max);
}
