import 'dart:convert';
import 'dart:io';

import 'package:civicdesk_calibrate/civicdesk_calibrate.dart';
import 'package:civicdesk_model/civicdesk_model.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void main() {
  test('offline calibration achieves 100% danger recall and full seed routing accuracy', () {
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

    final report = CalibrationSuite.evaluateOffline(
      CalibrationSuite.seedCases,
      cardsById,
    );
    expect(report.dangerRecall, equals(1.0));
    expect(report.dangerFalseAlarms, equals(0));
    expect(report.primaryAccuracy, equals(1.0));
    expect(report.failures, isEmpty);
    expect(report.meanDangerBrier, lessThan(0.05));
  });
}
