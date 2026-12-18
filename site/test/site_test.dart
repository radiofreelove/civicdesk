import 'dart:io';

import 'package:civicdesk_rules/civicdesk_rules.dart';
import 'package:civicdesk_site/civicdesk_site.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void main() {
  test(
    'builds zero-JS accessible Editorial HTML pages and strict headers',
    () async {
      final root = _findRepoRoot();
      final tempOut = Directory.systemTemp.createTempSync(
        'civicdesk_site_test_',
      );
      addTearDown(() => tempOut.deleteSync(recursive: true));

      final result = await buildSite(
        routesDir: p.join(root, 'routes'),
        siteDir: p.join(root, 'site'),
        edgeDir: p.join(root, 'edge'),
        outputDir: tempOut.path,
      );

      expect(result.cardsLoaded, greaterThanOrEqualTo(10));
      expect(result.files, contains('_headers'));
      expect(result.files, contains('assets/manifest.json'));
      expect(result.files, contains('index.html'));
      expect(result.files, contains('directory/index.html'));
      expect(result.files, contains('privacy/index.html'));
      expect(result.files, contains('safety/index.html'));
      expect(result.files, contains('fonts/gelasio-latin-500-normal.woff2'));
      expect(result.files, contains('fonts/gelasio-latin-600-normal.woff2'));
      expect(result.files, contains('fonts/lato-latin-400-normal.woff2'));
      expect(result.files, contains('fonts/lato-latin-700-normal.woff2'));
      expect(
        result.files,
        contains('fonts/red-hat-mono-latin-500-normal.woff2'),
      );
      expect(
        result.files.where(
          (f) => f.contains('plus-jakarta-sans') || f.contains('open-sans'),
        ),
        isEmpty,
      );

      final safetyHtml = File(p.join(tempOut.path, 'safety/index.html'))
          .readAsStringSync();
      expect(safetyHtml, contains('tel:911'));
      expect(safetyHtml, contains('tel:18007997233'));
      expect(safetyHtml, contains('/us/crisis-lifeline-988/'));

      final headers = File(p.join(tempOut.path, '_headers')).readAsStringSync();
      final cspCount = RegExp(
        r'^\s*Content-Security-Policy:',
        multiLine: true,
      ).allMatches(headers).length;
      expect(cspCount, equals(1));
      expect(headers, contains("script-src 'none'"));

      final htmlFiles = tempOut
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => p.extension(f.path) == '.html')
          .toList();
      expect(htmlFiles, isNotEmpty);

      for (final file in htmlFiles) {
        final raw = file.readAsStringSync();
        expect(
          raw.toLowerCase(),
          isNot(contains('<script')),
          reason: '${file.path} must contain zero script tags.',
        );
        expect(
          CopyRules.checkDyslexiaHtml(p.basename(file.path), raw),
          isEmpty,
          reason: '${file.path} failed UK Home Office HTML check.',
        );

        final doc = html_parser.parse(raw);
        expect(doc.querySelector('html')?.attributes['lang'], equals('en'));
        expect(doc.querySelectorAll('h1').length, equals(1));
        expect(doc.querySelector('main#main-content'), isNotNull);
      }

      final sitemapXml = File(p.join(tempOut.path, 'sitemap.xml'))
          .readAsStringSync();
      final cards = loadRouteCards(p.join(root, 'routes'));
      final expectedMaxDate = cards
          .map((c) => c.lastChecked)
          .reduce((a, b) => a.compareTo(b) >= 0 ? a : b);
      expect(sitemapXml, contains('<lastmod>$expectedMaxDate</lastmod>'));
    },
  );
}

String _findRepoRoot() {
  var dir = Directory.current;
  while (!File(p.join(dir.path, 'pubspec.yaml')).existsSync() ||
      !Directory(p.join(dir.path, 'routes')).existsSync()) {
    final parent = dir.parent;
    if (parent.path == dir.path) {
      throw StateError('Could not locate CivicDesk repo root.');
    }
    dir = parent;
  }
  return dir.path;
}
