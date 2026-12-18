import 'dart:convert';

import 'package:civicdesk_decide/civicdesk_decide.dart';
import 'package:civicdesk_model/civicdesk_model.dart';
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;

/// Drift or broken-link finding reported by the weekly Watch CLI.
final class WatchFlag {
  const WatchFlag({
    required this.cardId,
    required this.sourceUrl,
    required this.reason,
    required this.newSha256,
    this.isWarning = false,
  });

  final String cardId;
  final String sourceUrl;
  final String reason;
  final String newSha256;
  final bool isWarning;
}

/// Evaluates whether official sources changed and runs Decision 2 card assertions.
final class WatchRunner {
  WatchRunner({
    http.Client? httpClient,
    this.decisionClient,
    this.guard = const SpendGuard(),
  }) : _http = httpClient ?? http.Client();

  static const String userAgent =
      'CivicDeskWatch/1.0 (+https://civicdesk.net/how-it-works/)';

  static final RegExp _httpsUrlRe = RegExp(
    r'''https://[A-Za-z0-9][^\s"'<>)\]}]*''',
  );

  final http.Client _http;
  final Decision2Client? decisionClient;
  final SpendGuard guard;

  int _lastCallSpentMicros = 0;

  /// Actual or estimated micro-dollars spent by the most recent [checkCard] call.
  int get lastCallSpentMicros => _lastCallSpentMicros;

  /// Computes a normalized SHA-256 fingerprint for HTML or extracted text.
  static String fingerprintText(String raw) {
    final normalized = raw.replaceAll(RegExp(r'\s+'), ' ').trim();
    return sha256.convert(utf8.encode(normalized)).toString();
  }

  /// Extracts unique `https://` URLs from [text], trimming trailing sentence punctuation.
  static List<String> extractHttpsUrls(String text) {
    final seen = <String>{};
    final urls = <String>[];
    for (final match in _httpsUrlRe.allMatches(text)) {
      var candidate = match.group(0)!;
      while (candidate.isNotEmpty &&
          (candidate.endsWith('.') ||
              candidate.endsWith(',') ||
              candidate.endsWith(';') ||
              candidate.endsWith(':'))) {
        candidate = candidate.substring(0, candidate.length - 1);
      }
      final uri = Uri.tryParse(candidate);
      if (uri != null &&
          uri.scheme == 'https' &&
          uri.host.isNotEmpty &&
          seen.add(candidate)) {
        urls.add(candidate);
      }
    }
    return urls;
  }

  /// Checks HTTP status across a single [card]'s official URL, web channels, and sources.
  Future<List<WatchFlag>> checkCard({
    required RouteCard card,
    required bool dryRun,
    Map<String, String>? sourceContentsByUrl,
    int monthSpentMicros = 0,
    bool linksOnly = false,
  }) async {
    _lastCallSpentMicros = 0;
    final flags = <WatchFlag>[];
    final fetchedBodies = <String, String>{};

    final candidateUrls = <String>[
      card.officialUrl,
      for (final channel in card.contactChannels)
        if (channel.value.startsWith('https://') ||
            channel.value.startsWith('http://'))
          channel.value,
      for (final source in card.sources) source.url,
    ];
    final seenUrls = <String>{};
    final urlsToCheck = [
      for (final url in candidateUrls)
        if (seenUrls.add(url)) url,
    ];

    for (final url in urlsToCheck) {
      if (sourceContentsByUrl != null) {
        if (sourceContentsByUrl.containsKey(url)) {
          fetchedBodies[url] = sourceContentsByUrl[url]!;
        }
        continue;
      }
      if (dryRun && !linksOnly) {
        continue;
      }
      final result = await _fetchUrl(cardId: card.id, url: url);
      if (result.flag != null) {
        flags.add(result.flag!);
      } else if (result.body != null) {
        fetchedBodies[url] = result.body!;
      }
    }

    if (linksOnly) {
      return flags;
    }

    final fetchedSources = <(CardSource source, String body, String digest)>[];
    final changedSources = <(CardSource source, String body, String digest)>[];
    for (final source in card.sources) {
      final rawBody = fetchedBodies[source.url];
      if (rawBody == null) {
        continue;
      }
      final digest = fingerprintText(rawBody);
      fetchedSources.add((source, rawBody, digest));
      if (source.lastCheckedSha256 == null ||
          source.lastCheckedSha256 != digest) {
        changedSources.add((source, rawBody, digest));
      }
    }

    if (changedSources.isEmpty) {
      return flags;
    }

    if (dryRun || decisionClient == null) {
      for (final (source, _, digest) in changedSources) {
        flags.add(
          WatchFlag(
            cardId: card.id,
            sourceUrl: source.url,
            reason: 'Source fingerprint changed (dry run; AI check skipped).',
            newSha256: digest,
          ),
        );
      }
      return flags;
    }

    final perSourceMax = (24000 ~/ fetchedSources.length).clamp(2000, 24000);
    final combinedInput = [
      for (final (source, rawBody, _) in fetchedSources)
        '[SOURCE: ${source.url}]\n${_stripHtml(rawBody).sliceMax(perSourceMax)}',
    ].join('\n\n').sliceMax(24000);

    final primaryChanged = changedSources.first;
    final req = Decision2Schemas.buildBackOfficeCardWatchRequest(
      card: card,
      sourceInput: combinedInput,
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
          sourceUrl: primaryChanged.$1.url,
          reason: 'Skipped Decision 2 verification: ${verdict.reason}',
          newSha256: primaryChanged.$3,
        ),
      );
      return flags;
    }

    final response = await decisionClient!.postDecisionPayload(req);
    final usage = response['usage'] as Map<String, Object?>?;
    final usageMeta = response['usageMetadata'] as Map<String, Object?>?;
    final usedTokens =
        (usage?['total_input_tokens'] as num?)?.toInt() ??
        (usage?['totalInputTokens'] as num?)?.toInt() ??
        (usageMeta?['promptTokenCount'] as num?)?.toInt() ??
        tokens;
    _lastCallSpentMicros = guard.estimateDecisionCostMicros(
      inputTokens: usedTokens,
    );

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
          sourceUrl: changedSources.map((e) => e.$1.url).join(', '),
          reason:
              'Material change score=${matScore.toStringAsFixed(2)}; '
              'broken assertions: ${brokenAssertions.isEmpty ? 'none' : brokenAssertions.join(', ')}.',
          newSha256: primaryChanged.$3,
        ),
      );
    }

    return flags;
  }

  /// Checks HTTP status across extra URLs extracted from files such as UI sources.
  Future<List<WatchFlag>> checkExtraUrls({
    required String sourceLabel,
    required Iterable<String> urls,
  }) async {
    final flags = <WatchFlag>[];
    final seen = <String>{};
    for (final url in urls) {
      if (!seen.add(url)) {
        continue;
      }
      final result = await _fetchUrl(cardId: sourceLabel, url: url);
      if (result.flag != null) {
        flags.add(result.flag!);
      }
    }
    return flags;
  }

  Future<({String? body, WatchFlag? flag})> _fetchUrl({
    required String cardId,
    required String url,
  }) async {
    try {
      final resp = await _http.get(
        Uri.parse(url),
        headers: const {'user-agent': userAgent},
      );
      if (resp.statusCode == 403) {
        return (
          body: null,
          flag: WatchFlag(
            cardId: cardId,
            sourceUrl: url,
            reason: 'URL returned HTTP 403 (possible WAF; verify manually).',
            newSha256: '',
            isWarning: true,
          ),
        );
      }
      if (resp.statusCode >= 400) {
        return (
          body: null,
          flag: WatchFlag(
            cardId: cardId,
            sourceUrl: url,
            reason: 'URL returned HTTP ${resp.statusCode}.',
            newSha256: '',
          ),
        );
      }
      return (body: resp.body, flag: null);
    } catch (error) {
      return (
        body: null,
        flag: WatchFlag(
          cardId: cardId,
          sourceUrl: url,
          reason: 'Request error: $error',
          newSha256: '',
        ),
      );
    }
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
