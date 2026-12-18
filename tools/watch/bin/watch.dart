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
    ..addFlag(
      'links-only',
      defaultsTo: false,
      help: 'Check HTTP status of card and UI links without AI verification.',
    )
    ..addOption(
      'ui-file',
      help: 'Optional source file whose external https:// URLs should be link-checked.',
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
  final linksOnly = options.flag('links-only');
  final apiKey = Platform.environment['GEMINI_API_KEY'] ?? '';
  final runner = WatchRunner(
    decisionClient: (!dryRun && !linksOnly && apiKey.isNotEmpty)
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

  var hardFlags = 0;
  var warningFlags = 0;
  var monthSpentMicros = 0;
  for (final file in files) {
    final card = RouteCard.fromJson(
      jsonDecode(file.readAsStringSync()) as Map<String, Object?>,
    );
    final flags = await runner.checkCard(
      card: card,
      dryRun: dryRun,
      linksOnly: linksOnly,
      monthSpentMicros: monthSpentMicros,
    );
    monthSpentMicros += runner.lastCallSpentMicros;
    for (final flag in flags) {
      if (flag.isWarning) {
        warningFlags++;
        stdout.writeln(
          'WARN [${flag.cardId}] ${flag.sourceUrl}: ${flag.reason}',
        );
      } else {
        hardFlags++;
        stdout.writeln(
          'FLAG [${flag.cardId}] ${flag.sourceUrl}: ${flag.reason}',
        );
      }
    }
  }

  final uiFilePath = options.option('ui-file');
  if (uiFilePath != null && uiFilePath.isNotEmpty) {
    final uiFile = File(uiFilePath);
    if (!uiFile.existsSync()) {
      stderr.writeln('UI file not found: $uiFilePath');
      exitCode = 2;
      return;
    }
    if (!dryRun || linksOnly) {
      final urls = WatchRunner.extractHttpsUrls(uiFile.readAsStringSync());
      final uiFlags = await runner.checkExtraUrls(
        sourceLabel: uiFilePath,
        urls: urls,
      );
      for (final flag in uiFlags) {
        if (flag.isWarning) {
          warningFlags++;
          stdout.writeln(
            'WARN [${flag.cardId}] ${flag.sourceUrl}: ${flag.reason}',
          );
        } else {
          hardFlags++;
          stdout.writeln(
            'FLAG [${flag.cardId}] ${flag.sourceUrl}: ${flag.reason}',
          );
        }
      }
    }
  }

  stdout.writeln(
    'watch: checked ${files.length} card(s) (dryRun=$dryRun, linksOnly=$linksOnly), '
    '$hardFlags flag(s), $warningFlags warning(s), spent $monthSpentMicros micro-USD.',
  );
  if (hardFlags > 0) {
    exitCode = 1;
  }
}
