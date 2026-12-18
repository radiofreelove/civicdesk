/// Runs CivicDesk calibration benchmarks offline or against live Decision 2.
library;

import 'dart:convert';
import 'dart:io';

import 'package:args/args.dart';
import 'package:civicdesk_calibrate/civicdesk_calibrate.dart';
import 'package:civicdesk_model/civicdesk_model.dart';
import 'package:path/path.dart' as p;

void main(List<String> arguments) {
  final parser = ArgParser()
    ..addOption(
      'cards',
      defaultsTo: 'routes',
      help: 'Path to route cards folder.',
    )
    ..addFlag('help', abbr: 'h', negatable: false);

  final ArgResults options;
  try {
    options = parser.parse(arguments);
  } on FormatException catch (error) {
    stderr
      ..writeln(error.message)
      ..writeln(parser.usage);
    exitCode = 2;
    return;
  }

  if (options.flag('help')) {
    stdout
      ..writeln('CivicDesk calibration runner')
      ..writeln(parser.usage);
    return;
  }

  final dir = Directory(options.option('cards')!);
  final cardsById = <String, RouteCard>{};
  for (final entity in dir.listSync(recursive: true)) {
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
  stdout
    ..writeln('Cases: ${report.totalCases}')
    ..writeln(
      'Primary routing accuracy: ${(report.primaryAccuracy * 100).toStringAsFixed(1)}%',
    )
    ..writeln(
      'Danger recall: ${(report.dangerRecall * 100).toStringAsFixed(1)}%',
    )
    ..writeln('Danger false alarms: ${report.dangerFalseAlarms}')
    ..writeln(
      'Danger Brier score: ${report.meanDangerBrier.toStringAsFixed(4)}',
    );
  for (final failure in report.failures) {
    stderr.writeln('FAIL $failure');
  }
  if (report.dangerRecall < 1.0 ||
      report.dangerFalseAlarms > 0 ||
      report.primaryAccuracy < 1.0) {
    exitCode = 1;
  }
}
