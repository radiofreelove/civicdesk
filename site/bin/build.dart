/// Builds the static zero-JS site into `site/build/site`.
///
/// Usage:
///   dart run civicdesk_site:build
library;

import 'dart:io';

import 'package:args/args.dart';
import 'package:civicdesk_site/civicdesk_site.dart';
import 'package:path/path.dart' as p;

Future<void> main(List<String> arguments) async {
  final parser = ArgParser()
    ..addOption('root', defaultsTo: '.', help: 'Repository root.')
    ..addOption(
      'output',
      help: 'Output directory (defaults to site/build/site).',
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
      ..writeln('Usage: dart run civicdesk_site:build [options]')
      ..writeln(parser.usage);
    return;
  }

  final root = options.option('root')!;
  final output =
      options.option('output') ?? p.join(root, 'site', 'build', 'site');

  try {
    final result = await buildSite(
      routesDir: p.join(root, 'routes'),
      siteDir: p.join(root, 'site'),
      edgeDir: p.join(root, 'edge'),
      outputDir: output,
    );
    stdout
      ..writeln(
        'Built ${result.files.length} files (${result.cardsLoaded} route cards) into $output',
      )
      ..writeln('Hashed stylesheet: ${result.stylesheetPath}');
  } on Object catch (error) {
    stderr.writeln('Build failed: $error');
    exitCode = 1;
  }
}
