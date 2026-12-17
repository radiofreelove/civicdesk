/// Exports `wiki/` markdown files with absolute GitHub URLs for `.wiki.git`.
library;

import 'dart:io';

import 'package:args/args.dart';
import 'package:civicdesk_repo_check/repo_check.dart';
import 'package:path/path.dart' as p;

void main(List<String> arguments) {
  final parser = ArgParser()
    ..addOption('root', defaultsTo: '.', help: 'Repository root.')
    ..addOption('out', help: 'Output directory for exported wiki pages.')
    ..addOption(
      'repository-url',
      defaultsTo: 'https://github.com/radiofreelove/civicdesk',
      help: 'GitHub repository URL.',
    )
    ..addOption('branch', defaultsTo: 'main', help: 'Default branch name.')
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
    stdout.writeln(parser.usage);
    return;
  }

  final outPath = options.option('out');
  if (outPath == null || outPath.isEmpty) {
    stderr.writeln('--out is required.');
    exitCode = 2;
    return;
  }

  final repo = Repo.scan(options.option('root')!);
  final wikiIssues = runAllChecks(repo)
      .where((f) => f.path.startsWith('wiki/'))
      .toList();
  if (wikiIssues.isNotEmpty) {
    for (final issue in wikiIssues) {
      stderr.writeln(issue.format());
    }
    exitCode = 1;
    return;
  }

  final exported = exportWikiPages(
    repo,
    repositoryUrl: options.option('repository-url')!,
    branch: options.option('branch')!,
  );
  final outDir = Directory(outPath)..createSync(recursive: true);
  for (final entry in exported.entries) {
    File(p.join(outDir.path, entry.key)).writeAsStringSync(entry.value);
  }
  stdout.writeln('Exported ${exported.length} wiki pages to ${outDir.path}.');
}
