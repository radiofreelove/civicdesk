import 'dart:io';

import 'package:civicdesk_compiler/civicdesk_compiler.dart';

Future<void> main(List<String> args) async {
  String? cliAsOf;
  var rootDir = Directory.current.path;
  var syncAppBundle = false;

  for (final arg in args) {
    if (arg.startsWith('--as-of=')) {
      cliAsOf = arg.substring('--as-of='.length);
    } else if (arg.startsWith('--root=')) {
      rootDir = arg.substring('--root='.length);
    } else if (arg == '--sync-app-bundle') {
      syncAppBundle = true;
    }
  }

  final summary = await CivicSiteBuilder.build(
    rootDir: rootDir,
    cliAsOf: cliAsOf,
    envAsOf: Platform.environment['CIVICDESK_AS_OF'],
    syncAppBundle: syncAppBundle,
  );

  stdout.writeln(
    'Dart/Jaspr build succeeded (as_of=${summary.asOf}, build_id=${summary.buildId}): '
    '${summary.workflowCount} workflows, ${summary.bridgeCount} Rung 5/6 bridges '
    '(${summary.proofViewCount} proof views), ${summary.conformanceCaseCount} conformance cases passed, '
    '${summary.routeCount} HTML routes generated.',
  );
}
