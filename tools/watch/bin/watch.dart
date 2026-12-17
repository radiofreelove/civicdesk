/// Weekly page watch CLI for CivicDesk route cards.
library;

import 'dart:convert';
import 'dart:io';

import 'package:args/args.dart';
import 'package:civicdesk_decide/civicdesk_decide.dart';
import 'package:civicdesk_model/civicdesk_model.dart';
import 'package:civicdesk_watch/civicdesk_watch.dart';
import 'package:path/path.dart' as p;

Future<void> main(List<String> arguments) async {
  final parser = ArgParser()
    ..addOption(
      'cards',
      defaultsTo: 'routes',
      help: 'Path to routes JSON directory.',
    )
    ..addFlag(
      'dry-run',
      defaultsTo: true,
      help: 'Skip live network and AI calls.',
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
      ..writeln('CivicDesk weekly official-source watch')
      ..writeln(parser.usage);
    return;
  }

  final dryRun = options.flag('dry-run');
  final apiKey = Platform.environment['GEMINI_API_KEY'] ?? '';
  final runner = WatchRunner(
    decisionClient: (!dryRun && apiKey.isNotEmpty)
        ? Decision2Client(apiKey: apiKey)
        : null,
  );

  final dir = Directory(options.option('cards')!);
  final files =
      dir
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => p.extension(f.path) == '.json')
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));

  var totalFlags = 0;
  for (final file in files) {
    final card = RouteCard.fromJson(
      jsonDecode(file.readAsStringSync()) as Map<String, Object?>,
    );
    final flags = await runner.checkCard(card: card, dryRun: dryRun);
    for (final flag in flags) {
      totalFlags++;
      stdout.writeln('FLAG [${flag.cardId}] ${flag.sourceUrl}: ${flag.reason}');
    }
  }
  stdout.writeln(
    'watch: checked ${files.length} card(s) (dryRun=$dryRun), $totalFlags flag(s).',
  );
}
