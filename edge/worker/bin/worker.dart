import 'dart:convert';
import 'dart:js_interop';

import 'package:civicdesk_decide/civicdesk_decide.dart';
import 'package:civicdesk_match/civicdesk_match.dart';
import 'package:civicdesk_model/civicdesk_model.dart';
import 'package:civicdesk_ui/civicdesk_ui.dart';

import 'package:civicdesk_worker/src/embedded_bundle.g.dart';
import 'package:civicdesk_worker/src/fetch_http_client.dart';

@JS('__civicdeskSetHandler')
external void _setJsHandler(JSFunction fn);

@JS('__civicdeskReadSpend')
external JSPromise<JSString> _readSpend(
  JSNumber reqId,
  JSString monthKey,
  JSString dayKey,
);

@JS('__civicdeskRecordSpend')
external JSPromise<JSAny?> _recordSpend(
  JSNumber reqId,
  JSString monthKey,
  JSString dayKey,
  JSNumber micros,
  JSBoolean isFallback,
);

final Map<String, RouteCard> _embeddedCardsById = _loadEmbeddedCards();
final SpendConfig _embeddedSpendConfig = _loadEmbeddedSpendConfig();
final SpendGuard _embeddedSpendGuard = SpendGuard(config: _embeddedSpendConfig);

void main() {
  _setJsHandler(_handleRequest.toJS);
}

JSPromise<JSString> _handleRequest(
  JSNumber reqId,
  JSString method,
  JSString path,
  JSString body,
  JSString apiKey,
  JSString utcDateIso,
) {
  return _routeAsync(
    reqId.toDartInt,
    method.toDart,
    path.toDart,
    body.toDart,
    apiKey.toDart,
    utcDateIso.toDart,
  ).then((res) => res.toJS).toJS;
}

Future<String> _routeAsync(
  int reqId,
  String method,
  String path,
  String body,
  String apiKey,
  String utcDateIso,
) async {
  final cardsById = _embeddedCardsById;
  final spendConfig = _embeddedSpendConfig;
  final guard = _embeddedSpendGuard;

  if (method == 'GET' && path == '/healthz') {
    final monthKey = 'month:${utcDateIso.substring(0, 7)}';
    final dayKey = 'day:${utcDateIso.substring(0, 10)}';
    final spend = await _queryD1Spend(reqId, monthKey, dayKey, spendConfig);
    final verdict = guard.check(
      purpose: CallPurpose.frontDoorAsk,
      monthSpentMicros: spend.monthMicros,
      daySpentMicros: spend.dayMicros,
      estimatedCallMicros: 200,
    );
    final aiActive = spend.ok && verdict.allowed && apiKey.trim().isNotEmpty;
    return jsonEncode({
      'status': 200,
      'contentType': 'application/json; charset=utf-8',
      'body': jsonEncode({
        'ok': true,
        'mode': aiActive ? 'decision2' : 'fallback_matcher',
      }),
    });
  }

  if (method == 'POST' && path == '/__rate_limited') {
    return _htmlResponse(
      429,
      CivicPages.buildRateLimitedDocument(
        stylesheetHref: embeddedStylesheetPath,
      ),
      headers: const {'Retry-After': '60'},
    );
  }

  if (method == 'POST' && path == '/__oversized') {
    return _htmlResponse(
      413,
      CivicPages.buildFrontDoorDocument(
        stylesheetHref: embeddedStylesheetPath,
        errorNotice: 'Your note was longer than allowed. Please shorten it to a few sentences.',
      ),
    );
  }

  if (method == 'GET' && (path == '/ask' || path == '/resolve')) {
    return _htmlResponse(
      200,
      CivicPages.buildFrontDoorDocument(
        stylesheetHref: embeddedStylesheetPath,
        infoNoticeTitle: 'Previous answers are not saved in the link',
        infoNotice: 'CivicDesk keeps your question private and never stores it in the URL. Ask again below or browse guides by state.',
      ),
    );
  }

  if (method == 'POST' && path == '/ask') {
    if (utf8.encode(body).length > 4096) {
      return _htmlResponse(
        413,
        CivicPages.buildFrontDoorDocument(
          stylesheetHref: embeddedStylesheetPath,
          errorNotice: 'Your note was longer than allowed. Please shorten it to a few sentences.',
        ),
      );
    }

    final form = _tryParseForm(body);
    if (form == null) {
      return _htmlResponse(
        400,
        CivicPages.buildFrontDoorDocument(
          stylesheetHref: embeddedStylesheetPath,
          errorNotice: 'Your request could not be read cleanly. Please type your question again.',
        ),
      );
    }
    final theme = CivicThemeMode.parse(form['theme']);
    final rawQuestion = form['question'] ?? '';
    final scrubbed = PiiScrubber.scrub(rawQuestion);
    if (scrubbed.isEmpty) {
      return _htmlResponse(
        400,
        CivicPages.buildFrontDoorDocument(
          stylesheetHref: embeddedStylesheetPath,
          theme: theme,
          errorNotice: 'Type a short sentence about what you need, or browse guides by state.',
        ),
      );
    }

    final monthKey = 'month:${utcDateIso.substring(0, 7)}';
    final dayKey = 'day:${utcDateIso.substring(0, 10)}';
    final spend = await _queryD1Spend(reqId, monthKey, dayKey, spendConfig);

    final reqPreviewJson = jsonEncode(
      Decision2Schemas.buildFrontDoorRequest(scrubbed),
    );
    final worstTokens = SpendGuard.estimateWorstCaseTokens(reqPreviewJson);
    final estMicros = guard.estimateDecisionCostMicros(
      inputTokens: worstTokens,
    );

    final verdict = guard.check(
      purpose: CallPurpose.frontDoorAsk,
      monthSpentMicros: spend.monthMicros,
      daySpentMicros: spend.dayMicros,
      estimatedCallMicros: estMicros,
    );

    late final DecisionVector vector;
    if (spend.ok && verdict.allowed && apiKey.trim().isNotEmpty) {
      try {
        final client = Decision2Client(
          apiKey: apiKey.trim(),
          httpClient: WorkerFetchHttpClient(),
        );
        final res = await client.evaluateFrontDoor(scrubbed);
        final actualMicros = res.inputTokens > 0
            ? guard.estimateDecisionCostMicros(inputTokens: res.inputTokens)
            : estMicros;
        await _safeRecordSpend(reqId, monthKey, dayKey, actualMicros, false);
        final safetyBackstop = PlainDartMatcher.evaluate(scrubbed);
        vector = res.vector.withSafetyBackstop(safetyBackstop);
      } on Object catch (error) {
        final definitiveClientRejection =
            error is DecisionApiException &&
            error.statusCode != null &&
            error.statusCode! >= 400 &&
            error.statusCode! < 500;
        final recordedMicros = definitiveClientRejection ? 0 : estMicros;
        await _safeRecordSpend(reqId, monthKey, dayKey, recordedMicros, true);
        vector = PlainDartMatcher.evaluate(scrubbed).copyWith(
          usedFallback: true,
          fallbackReason: FallbackReason.unavailable,
          sourceNote: 'fallback_unavailable',
        );
      }
    } else {
      await _safeRecordSpend(reqId, monthKey, dayKey, 0, true);
      final reason = (spend.ok && !verdict.allowed)
          ? FallbackReason.budgetCap
          : FallbackReason.unavailable;
      vector = PlainDartMatcher.evaluate(scrubbed).copyWith(
        usedFallback: true,
        fallbackReason: reason,
        sourceNote: reason == FallbackReason.budgetCap
            ? 'fallback_budget_cap'
            : 'fallback_unavailable',
      );
    }

    final resolution = RouteAssembler.resolve(
      vector: vector,
      cardsById: cardsById,
    );
    return _resolutionResponse(resolution, theme);
  }

  if (method == 'POST' && path == '/resolve') {
    if (utf8.encode(body).length > 4096) {
      return _htmlResponse(
        413,
        CivicPages.buildFrontDoorDocument(
          stylesheetHref: embeddedStylesheetPath,
          errorNotice: 'Your note was longer than allowed. Please shorten it to a few sentences.',
        ),
      );
    }

    final form = _tryParseForm(body);
    if (form == null) {
      return _htmlResponse(
        400,
        CivicPages.buildFrontDoorDocument(
          stylesheetHref: embeddedStylesheetPath,
          errorNotice: 'Your request could not be read cleanly. Please type your question again.',
        ),
      );
    }
    final theme = CivicThemeMode.parse(form['theme']);
    final token = form['vec'] ?? '';
    if (token.isEmpty) {
      return _htmlResponse(
        400,
        CivicPages.buildFrontDoorDocument(
          stylesheetHref: embeddedStylesheetPath,
          theme: theme,
          errorNotice: 'Session details were missing. Please ask again.',
        ),
      );
    }
    final DecisionVector vector;
    try {
      vector = DecisionVector.fromCompactToken(token);
    } on Object {
      return _htmlResponse(
        400,
        CivicPages.buildFrontDoorDocument(
          stylesheetHref: embeddedStylesheetPath,
          theme: theme,
          errorNotice: 'Please type your question again.',
        ),
      );
    }

    final stateOverride = CivicState.tryParse(form['state'] ?? '');
    final courtAnswer = switch (form['court_done']) {
      'yes' => CourtDoneAnswer.yes,
      'no' => CourtDoneAnswer.no,
      'unsure' => CourtDoneAnswer.unsure,
      _ => null,
    };

    if (form['step'] == 'tiebreak' && courtAnswer == null) {
      final tieState =
          stateOverride ??
          _mapStateKey(vector.residenceState.top().key) ??
          CivicState.ut;
      return _htmlResponse(
        400,
        CivicPages.buildTiebreakDocument(
          stylesheetHref: embeddedStylesheetPath,
          resolution: TiebreakResolution(
            vector: vector,
            routingReason: 'Missing court order selection.',
            resolvedState: tieState,
          ),
          theme: theme,
          errorNotice: 'Pick one option below before continuing.',
        ),
      );
    }

    final skipSafety = form['step'] == 'skip_safety';
    if (!skipSafety && stateOverride == null && courtAnswer == null) {
      return _htmlResponse(
        400,
        CivicPages.buildStateChoiceDocument(
          stylesheetHref: embeddedStylesheetPath,
          resolution: StateChoiceResolution(
            vector: vector,
            routingReason: 'Missing state selection.',
            topGuess: vector.residenceState.top().key,
          ),
          theme: theme,
          errorNotice: 'Pick one option below before continuing.',
        ),
      );
    }

    final resolution = RouteAssembler.resolve(
      vector: skipSafety ? vector.withoutSafetyTrigger() : vector,
      cardsById: cardsById,
      stateOverride: stateOverride,
      courtDoneOverride: courtAnswer,
    );
    return _resolutionResponse(resolution, theme);
  }

  return _htmlResponse(
    404,
    CivicPages.buildNotFoundDocument(stylesheetHref: embeddedStylesheetPath),
  );
}

Map<String, String>? _tryParseForm(String body) {
  try {
    return Uri.splitQueryString(body);
  } on Object {
    return null;
  }
}

CivicState? _mapStateKey(String key) {
  return switch (key) {
    'utah' => CivicState.ut,
    'idaho' => CivicState.id,
    'montana' => CivicState.mt,
    'wyoming' => CivicState.wy,
    'other' => CivicState.other,
    _ => null,
  };
}

String _resolutionResponse(RouteResolution resolution, CivicThemeMode theme) {
  switch (resolution) {
    case SafetyResolution(
      :final card,
      :final secondaryCard,
      :final isSelfHarmCrisis,
      :final resolvedState,
    ):
      return _htmlResponse(
        200,
        CivicPages.buildSafetyDocument(
          stylesheetHref: embeddedStylesheetPath,
          card: card,
          secondaryCard: secondaryCard,
          isSelfHarmCrisis: isSelfHarmCrisis,
          resolvedState: resolvedState,
          isSpanish: resolution.isSpanish,
          vectorToken: resolution.vector.toCompactToken(),
          theme: theme,
        ),
      );
    case StateChoiceResolution():
      return _htmlResponse(
        200,
        CivicPages.buildStateChoiceDocument(
          stylesheetHref: embeddedStylesheetPath,
          resolution: resolution,
          theme: theme,
        ),
      );
    case TiebreakResolution():
      return _htmlResponse(
        200,
        CivicPages.buildTiebreakDocument(
          stylesheetHref: embeddedStylesheetPath,
          resolution: resolution,
          theme: theme,
        ),
      );
    case OutOfScopeResolution():
      return _htmlResponse(
        200,
        CivicPages.buildOutOfScopeDocument(
          stylesheetHref: embeddedStylesheetPath,
          resolution: resolution,
          theme: theme,
        ),
      );
    case RoutePassResolution():
      return _htmlResponse(
        200,
        CivicPages.buildRoutePassDocument(
          stylesheetHref: embeddedStylesheetPath,
          resolution: resolution,
          theme: theme,
        ),
      );
  }
}

String _htmlResponse(
  int status,
  UiElement doc, {
  Map<String, String>? headers,
}) {
  return jsonEncode({
    'status': status,
    'contentType': 'text/html; charset=utf-8',
    'body': renderHtmlDocument(doc),
    'headers': ?headers,
  });
}

Future<({bool ok, int monthMicros, int dayMicros})> _queryD1Spend(
  int reqId,
  String monthKey,
  String dayKey,
  SpendConfig spendConfig,
) async {
  try {
    final raw = await _readSpend(reqId.toJS, monthKey.toJS, dayKey.toJS).toDart;
    final map = jsonDecode(raw.toDart) as Map<String, Object?>;
    if (map['ok'] != true) {
      return (
        ok: false,
        monthMicros: spendConfig.monthlyHardStopMicros,
        dayMicros: spendConfig.dailyFrontDoorCapMicros,
      );
    }
    return (
      ok: true,
      monthMicros: (map['monthMicros'] as num?)?.toInt() ?? 0,
      dayMicros: (map['dayMicros'] as num?)?.toInt() ?? 0,
    );
  } on Object {
    return (
      ok: false,
      monthMicros: spendConfig.monthlyHardStopMicros,
      dayMicros: spendConfig.dailyFrontDoorCapMicros,
    );
  }
}

Future<void> _safeRecordSpend(
  int reqId,
  String monthKey,
  String dayKey,
  int micros,
  bool isFallback,
) async {
  try {
    await _recordSpend(
      reqId.toJS,
      monthKey.toJS,
      dayKey.toJS,
      micros.toJS,
      isFallback.toJS,
    ).toDart;
  } on Object {
    // Non-fatal: spend logging errors must never break visitor guidance.
  }
}

Map<String, RouteCard> _loadEmbeddedCards() {
  final out = <String, RouteCard>{};
  for (final raw in embeddedRoutesJson.values) {
    final decoded = jsonDecode(raw) as Map<String, Object?>;
    final card = RouteCard.fromJson(decoded);
    out[card.id] = card;
  }
  return out;
}

SpendConfig _loadEmbeddedSpendConfig() {
  if (embeddedModelsJson == '{}') {
    return SpendConfig.defaults;
  }
  final decoded = jsonDecode(embeddedModelsJson) as Map<String, Object?>;
  return SpendConfig.fromJson(decoded);
}
