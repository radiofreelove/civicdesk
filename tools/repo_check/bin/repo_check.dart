/// Runs all repository hygiene, documentation, and security checks.
library;

import 'dart:io';

import 'package:args/args.dart';
import 'package:civicdesk_repo_check/repo_check.dart';

void main(List<String> arguments) {
  final parser = ArgParser()
    ..addOption('root', defaultsTo: '.', help: 'Repository root.')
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
      ..writeln('CivicDesk repository checks')
      ..writeln(parser.usage);
    return;
  }

  final repo = Repo.scan(options.option('root')!);
  final findings = runAllChecks(repo);
  for (final finding in findings) {
    stdout.writeln(finding.format());
  }
  stdout.writeln(
    findings.isEmpty
        ? 'repo_check: all checks passed on ${repo.files.length} files.'
        : 'repo_check: ${findings.length} finding(s).',
  );
  if (findings.isNotEmpty) {
    exitCode = 1;
  }
}
