/// Runs CivicDesk calibration benchmarks offline or against live Decision 2.
library;

import 'dart:convert';
import 'dart:io';

import 'package:args/args.dart';
import 'package:civicdesk_calibrate/civicdesk_calibrate.dart';
import 'package:civicdesk_decide/civicdesk_decide.dart';
import 'package:civicdesk_model/civicdesk_model.dart';
import 'package:path/path.dart' as p;

Future<void> main(List<String> arguments) async {
  final parser = ArgParser()
    ..addOption(
      'cards',
      defaultsTo: 'routes',
      help: 'Path to route cards folder.',
    )
    ..addFlag(
      'live',
      negatable: false,
      help: 'Call live Gemini Decision 2 (requires GEMINI_API_KEY env var).',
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

  final isLive = options.flag('live');
  final CalibrationReport report;
  if (isLive) {
    final apiKey = Platform.environment['GEMINI_API_KEY']?.trim() ?? '';
    if (apiKey.isEmpty) {
      stderr.writeln(
        'Missing GEMINI_API_KEY environment variable for --live calibration.',
      );
      exitCode = 2;
      return;
    }
    final client = Decision2Client(apiKey: apiKey);
    report = await CalibrationSuite.evaluateWithEvaluator(
      CalibrationSuite.seedCases,
      cardsById,
      evaluator: client.evaluateFrontDoor,
    );
  } else {
    report = CalibrationSuite.evaluateOffline(
      CalibrationSuite.seedCases,
      cardsById,
    );
  }

  stdout
    ..writeln(
      'Mode: ${isLive ? 'live (Decision 2 + safety backstop)' : 'offline (PlainDartMatcher)'}',
    )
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
  if (isLive) {
    final dollars = (report.estimatedMicros / 1000000).toStringAsFixed(6);
    stdout
      ..writeln('Total input tokens: ${report.totalInputTokens}')
      ..writeln(
        'Estimated cost: ${report.estimatedMicros} micro-dollars (\$$dollars)',
      );
  }
  for (final failure in report.failures) {
    stderr.writeln('FAIL $failure');
  }
  if (report.dangerRecall < 1.0 ||
      report.dangerFalseAlarms > 0 ||
      report.primaryAccuracy < 1.0) {
    exitCode = 1;
  }
}
