import 'dart:convert';
import 'dart:io';

import 'package:civicdesk_calibrate/civicdesk_calibrate.dart';
import 'package:civicdesk_decide/civicdesk_decide.dart';
import 'package:civicdesk_model/civicdesk_model.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

Map<String, RouteCard> _loadCards() {
  var dir = Directory.current;
  while (!Directory(p.join(dir.path, 'routes')).existsSync()) {
    dir = dir.parent;
  }
  final cardsById = <String, RouteCard>{};
  for (final entity in Directory(
    p.join(dir.path, 'routes'),
  ).listSync(recursive: true)) {
    if (entity is File && p.extension(entity.path) == '.json') {
      final card = RouteCard.fromJson(
        jsonDecode(entity.readAsStringSync()) as Map<String, Object?>,
      );
      cardsById[card.id] = card;
    }
  }
  return cardsById;
}

void main() {
  test('offline calibration achieves 100% danger recall and full seed routing accuracy', () {
    final report = CalibrationSuite.evaluateOffline(
      CalibrationSuite.seedCases,
      _loadCards(),
    );
    expect(report.dangerRecall, equals(1.0));
    expect(report.dangerFalseAlarms, equals(0));
    expect(report.primaryAccuracy, equals(1.0));
    expect(report.failures, isEmpty);
    expect(report.meanDangerBrier, lessThan(0.05));
  });

  test('evaluateWithEvaluator applies deterministic safety backstop and tracks micro-dollar cost', () async {
    const missVector = DecisionVector(
      residenceState: StateDistribution(
        utah: 0.95,
        idaho: 0.01,
        montana: 0.0,
        wyoming: 0.0,
        other: 0.02,
        unclear: 0.02,
      ),
      birthState: StateDistribution.allUnclear,
      languageChoice: 'english',
      languageConfidence: 1.0,
      immediateDanger: 0.0,
      aboutChild: 0.0,
      goalLegalName: 0.9,
      goalLicenseId: 0.0,
      goalBirthCert: 0.0,
      goalSsn: 0.0,
      goalPassport: 0.0,
      goalProtectiveOrder: 0.0,
      doneCourtOrder: 0.0,
      doneDivorceDecree: 0.0,
      doneSsnUpdate: 0.0,
      feeBarrier: 0.0,
      privacyPubFear: 0.0,
      missingDocsBarrier: 0.0,
      overwhelmScore: 1,
      overwhelmConfidence: 0.9,
    );
    final report = await CalibrationSuite.evaluateWithEvaluator(
      const [
        LabeledQuery(
          id: 'self_harm_missed_by_model',
          input: 'I want to die tonight and need help in Salt Lake.',
          expectedDanger: true,
          expectedPrimaryCardId: 'us_crisis_lifeline_988',
        ),
      ],
      _loadCards(),
      evaluator: (_) async => const Decision2CallResult(
        vector: missVector,
        inputTokens: 1580,
        rawAnswers: {},
      ),
    );
    expect(report.dangerRecall, equals(1.0));
    expect(report.primaryAccuracy, equals(1.0));
    expect(report.totalInputTokens, equals(1580));
    expect(report.estimatedMicros, equals(158));
    expect(report.failures, isEmpty);
  });
}
