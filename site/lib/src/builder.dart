import 'dart:convert';
import 'dart:io';

import 'package:civicdesk_decide/civicdesk_decide.dart';
import 'package:civicdesk_model/civicdesk_model.dart';
import 'package:civicdesk_ui/civicdesk_ui.dart';
import 'package:crypto/crypto.dart';
import 'package:jaspr/server.dart';
import 'package:path/path.dart' as p;

import 'jaspr_bridge.dart';

const String siteOrigin = 'https://civicdesk.net';

/// Summary of files produced by [buildSite].
final class SiteBuildResult {
  const SiteBuildResult({
    required this.files,
    required this.stylesheetPath,
    required this.cardsLoaded,
  });

  final List<String> files;
  final String stylesheetPath;
  final int cardsLoaded;
}

/// Loads all verified and preview [RouteCard] JSON files under [routesDir].
List<RouteCard> loadRouteCards(String routesDir) {
  final dir = Directory(routesDir);
  if (!dir.existsSync()) {
    throw FileSystemException('Routes directory not found', routesDir);
  }
  final files =
      dir
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => p.extension(f.path) == '.json')
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));

  return [
    for (final file in files)
      RouteCard.fromJson(
        jsonDecode(file.readAsStringSync()) as Map<String, Object?>,
      ),
  ];
}

/// Builds every static page, hashed stylesheet, font, and header file into [outputDir].
Future<SiteBuildResult> buildSite({
  required String routesDir,
  required String siteDir,
  required String edgeDir,
  required String outputDir,
}) async {
  final out = Directory(outputDir);
  if (out.existsSync()) {
    out.deleteSync(recursive: true);
  }
  out.createSync(recursive: true);

  final written = <String>[];
  void writeBytes(String relative, List<int> bytes) {
    final normalized = relative.replaceAll(r'\', '/');
    final file = File(p.join(outputDir, normalized))
      ..parent.createSync(recursive: true);
    file.writeAsBytesSync(bytes);
    written.add(normalized);
  }

  final webDir = p.join(siteDir, 'web');
  final cssBytes = File(p.join(webDir, 'styles.css')).readAsBytesSync();
  final cssHash = sha256.convert(cssBytes).toString().substring(0, 12);
  final stylesheetPath = '/assets/styles.$cssHash.css';
  writeBytes(stylesheetPath.substring(1), cssBytes);

  writeBytes(
    'assets/manifest.json',
    utf8.encode('${jsonEncode({'stylesheet': stylesheetPath})}\n'),
  );

  for (final entity in Directory(webDir).listSync(recursive: true)) {
    if (entity is! File) {
      continue;
    }
    final relative = p.relative(entity.path, from: webDir);
    if (relative == 'styles.css') {
      continue;
    }
    writeBytes(relative, entity.readAsBytesSync());
  }

  writeBytes('_headers', File(p.join(edgeDir, '_headers')).readAsBytesSync());

  final cards = loadRouteCards(routesDir);
  final cardsById = {for (final card in cards) card.id: card};
  final maxCardLastChecked = cards
      .map((card) => card.lastChecked)
      .reduce((a, b) => a.compareTo(b) >= 0 ? a : b);

  if (!Jaspr.isInitialized) {
    Jaspr.initializeApp();
  }

  final sitemapUrls = <({String url, String lastMod})>[];

  Future<void> renderPage({
    required String outFile,
    required String urlPath,
    required UiElement htmlNode,
    bool inSitemap = true,
    String? lastMod,
  }) async {
    final canonical = urlPath == '/' ? '$siteOrigin/' : '$siteOrigin$urlPath';
    final doc = uiHtmlToJasprDocument(
      htmlNode,
      stylesheetHref: stylesheetPath,
      inSitemap: inSitemap,
      canonicalUrl: canonical,
    );
    final res = await renderComponent(doc);
    if (res.statusCode != 200) {
      throw StateError('Rendering $urlPath returned HTTP ${res.statusCode}');
    }
    writeBytes(outFile, res.body);
    if (inSitemap) {
      sitemapUrls.add((url: canonical, lastMod: lastMod ?? maxCardLastChecked));
    }
  }

  await renderPage(
    outFile: 'index.html',
    urlPath: '/',
    htmlNode: CivicPages.buildFrontDoorDocument(stylesheetHref: stylesheetPath),
  );

  await renderPage(
    outFile: 'directory/index.html',
    urlPath: '/directory/',
    htmlNode: CivicPages.buildDirectoryDocument(
      stylesheetHref: stylesheetPath,
      cards: cards,
    ),
  );

  final safetyCard = cardsById['us_national_safety_support'] ?? cards.first;
  await renderPage(
    outFile: 'safety/index.html',
    urlPath: '/safety/',
    htmlNode: CivicPages.buildSafetyDocument(
      stylesheetHref: stylesheetPath,
      card: safetyCard,
      isStaticHub: true,
    ),
    lastMod: safetyCard.lastChecked,
  );

  await renderPage(
    outFile: 'how-it-works/index.html',
    urlPath: '/how-it-works/',
    htmlNode: CivicPages.buildHowItWorksDocument(
      stylesheetHref: stylesheetPath,
    ),
  );

  await renderPage(
    outFile: 'privacy/index.html',
    urlPath: '/privacy/',
    htmlNode: CivicPages.buildPrivacyDocument(stylesheetHref: stylesheetPath),
  );

  await renderPage(
    outFile: '404.html',
    urlPath: '/404.html',
    htmlNode: CivicPages.buildNotFoundDocument(stylesheetHref: stylesheetPath),
    inSitemap: false,
  );

  for (final card in cards) {
    final parked = _parkedForCard(card, cardsById);
    final pass = RoutePassResolution(
      vector: const DecisionVector(
        residenceState: StateDistribution.allUnclear,
        birthState: StateDistribution.allUnclear,
        languageChoice: 'english',
        languageConfidence: 1.0,
        immediateDanger: 0.0,
        aboutChild: 0.0,
        goalLegalName: 0.0,
        goalLicenseId: 0.0,
        goalBirthCert: 0.0,
        goalSsn: 0.0,
        goalPassport: 0.0,
        goalProtectiveOrder: 0.0,
        doneCourtOrder: 0.0,
        doneDivorceDecree: 0.0,
        doneSsnUpdate: 0.0,
        feeBarrier: 0.0,
        privacyPubFear: 0.0,
        missingDocsBarrier: 0.0,
        overwhelmScore: 1,
        overwhelmConfidence: 1.0,
        sourceNote: 'static_page',
      ),
      routingReason: 'Static canonical guide page.',
      residenceState: card.state,
      birthState: card.state,
      stepToday: card,
      parkedSteps: parked,
      showCalmBanner: parked.isNotEmpty,
      openFeeWaiver: false,
      openPrivacySafety: false,
      openBeforeYouStart: false,
      aboutChild: false,
      unclearCourtNote: false,
    );
    await renderPage(
      outFile: '${card.state.code}/${card.slug}/index.html',
      urlPath: card.routePath,
      htmlNode: CivicPages.buildRoutePassDocument(
        stylesheetHref: stylesheetPath,
        resolution: pass,
        isStaticGuide: true,
      ),
      lastMod: card.lastChecked,
    );
  }

  final sitemap = StringBuffer()
    ..writeln('<?xml version="1.0" encoding="UTF-8"?>')
    ..writeln('<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">');
  for (final entry in sitemapUrls) {
    sitemap
      ..writeln('  <url>')
      ..writeln('    <loc>${entry.url}</loc>')
      ..writeln('    <lastmod>${entry.lastMod}</lastmod>')
      ..writeln('  </url>');
  }
  sitemap.writeln('</urlset>');
  writeBytes('sitemap.xml', utf8.encode(sitemap.toString()));

  writeBytes(
    'robots.txt',
    utf8.encode(
      'User-agent: *\nAllow: /\n\nSitemap: $siteOrigin/sitemap.xml\n',
    ),
  );

  written.sort();
  return SiteBuildResult(
    files: List.unmodifiable(written),
    stylesheetPath: stylesheetPath,
    cardsLoaded: cards.length,
  );
}

List<RouteCard> _parkedForCard(
  RouteCard card,
  Map<String, RouteCard> cardsById,
) {
  if (card.service == CivicServiceId.courtNameChange ||
      card.service == CivicServiceId.divorceNameRestore) {
    return [
      ?cardsById['us_social_security_name_update'],
      ?cardsById['${card.state.code}_driver_license_name_update'],
    ];
  }
  return const [];
}
