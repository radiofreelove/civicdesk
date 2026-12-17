/// Validates CivicDesk route cards, built-in examples, or plain sentences
/// against the UK Home Office accessibility and common-language rules.
///
/// Usage:
///   dart run packages/civicdesk_rules/bin/check_copy.dart --example
///   dart run packages/civicdesk_rules/bin/check_copy.dart --cards routes
///   dart run packages/civicdesk_rules/bin/check_copy.dart --text "Your sentence."
library;

import 'dart:convert';
import 'dart:io';

import 'package:args/args.dart';
import 'package:civicdesk_model/civicdesk_model.dart';
import 'package:civicdesk_rules/civicdesk_rules.dart';
import 'package:path/path.dart' as p;

void main(List<String> arguments) {
  exitCode = run(arguments);
}

int run(List<String> arguments, {StringSink? out, StringSink? err}) {
  final stdoutSink = out ?? stdout;
  final stderrSink = err ?? stderr;
  final parser = ArgParser()
    ..addFlag(
      'example',
      negatable: false,
      help: 'Run worked passing and failing plain-language examples.',
    )
    ..addOption(
      'cards',
      help: 'Directory of JSON route cards to validate recursively.',
    )
    ..addOption('text', help: 'Single plain sentence or paragraph to check.')
    ..addFlag('help', abbr: 'h', negatable: false);

  final ArgResults options;
  try {
    options = parser.parse(arguments);
  } on FormatException catch (error) {
    stderrSink
      ..writeln(error.message)
      ..writeln(parser.usage);
    return 2;
  }

  if (options.flag('help') ||
      (!options.flag('example') &&
          options.option('cards') == null &&
          options.option('text') == null)) {
    stdoutSink
      ..writeln('CivicDesk plain-language and UK Home Office copy checker')
      ..writeln(parser.usage);
    return options.flag('help') ? 0 : 2;
  }

  if (options.flag('example')) {
    return _runExamples(stdoutSink);
  }

  final singleText = options.option('text');
  if (singleText != null) {
    final findings = CopyRules.checkStandaloneText('input', singleText);
    if (findings.isEmpty) {
      stdoutSink.writeln('PASS: 0 findings.');
      return 0;
    }
    for (final finding in findings) {
      stdoutSink.writeln(finding.format());
    }
    return 1;
  }

  final cardsDir = options.option('cards')!;
  return _checkCardsDirectory(cardsDir, stdoutSink, stderrSink);
}

int _runExamples(StringSink out) {
  const examples = [
    (
      label: 'Pass: plain everyday filing step',
      text: 'You can ask the court to waive the fee using the free fee waiver form.',
      expectPass: true,
    ),
    (
      label: 'Fail: legalese jargon',
      text:
          'Petitioner must file an affidavit in forma pauperis prior to court.',
      expectPass: false,
    ),
    (
      label: 'Fail: idiom (Autism & Deaf poster)',
      text: 'Do not worry about the red tape when you jump through hoops.',
      expectPass: false,
    ),
    (
      label: 'Fail: ALL CAPS word (Dyslexia poster)',
      text: 'Bring your REAL identification card to the counter.',
      expectPass: false,
    ),
    (
      label: 'Pass: official term quoted and explained',
      text: 'Ask the clerk for an "ex parte" order, which means an emergency temporary order before a full hearing.',
      expectPass: true,
    ),
  ];

  var failures = 0;
  out.writeln('CivicDesk worked plain-language examples (zero network calls):');
  for (final item in examples) {
    final findings = CopyRules.checkStandaloneText(
      'example',
      item.text,
      allowedOfficialTerms: const {'ex parte'},
    );
    final passed = findings.isEmpty;
    final ok = passed == item.expectPass;
    if (!ok) {
      failures++;
    }
    out.writeln(
      '  ${ok ? "OK" : "MISMATCH"} | ${item.label} -> ${findings.length} finding(s)',
    );
    for (final f in findings) {
      out.writeln('       ${f.format()}');
    }
  }
  return failures == 0 ? 0 : 1;
}

int _checkCardsDirectory(String dirPath, StringSink out, StringSink err) {
  final dir = Directory(dirPath);
  if (!dir.existsSync()) {
    err.writeln('Cards directory not found: $dirPath');
    return 2;
  }

  final files =
      dir
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => p.extension(f.path) == '.json')
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));

  if (files.isEmpty) {
    err.writeln('No .json route cards found under $dirPath.');
    return 2;
  }

  var totalFindings = 0;
  for (final file in files) {
    final decoded = jsonDecode(file.readAsStringSync());
    if (decoded is! Map<String, Object?>) {
      err.writeln('${file.path}: root JSON value must be an object.');
      return 1;
    }
    final card = RouteCard.fromJson(decoded);
    final findings = CopyRules.checkRouteCard(card);
    if (findings.isEmpty) {
      out.writeln('PASS ${file.path} (${card.id})');
    } else {
      totalFindings += findings.length;
      out.writeln('FAIL ${file.path} (${card.id}):');
      for (final f in findings) {
        out.writeln('  ${f.format()}');
      }
    }
  }
  out.writeln(
    'Checked ${files.length} route card(s): $totalFindings finding(s).',
  );
  return totalFindings == 0 ? 0 : 1;
}
