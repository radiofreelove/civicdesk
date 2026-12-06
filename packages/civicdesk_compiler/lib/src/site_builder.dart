import 'dart:convert';
import 'dart:io';

import 'package:civicdesk_core/civicdesk_core.dart';
import 'package:civicdesk_web/civicdesk_web.dart';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

import 'favicon_ico.dart';
import 'registry_loader.dart';

class BuildSummary {
  const BuildSummary({
    required this.asOf,
    required this.buildId,
    required this.workflowCount,
    required this.bridgeCount,
    required this.proofViewCount,
    required this.conformanceCaseCount,
    required this.routeCount,
    this.asOfByJurisdiction = const {},
  });

  final String asOf;
  final String buildId;
  final int workflowCount;
  final int bridgeCount;
  final int proofViewCount;
  final int conformanceCaseCount;
  final int routeCount;
  final Map<String, String> asOfByJurisdiction;
}

/// Pure Dart static site and `/v1/` open-API compiler for CivicDesk.
abstract final class CivicSiteBuilder {
  /// Single canonical production origin shared across sitemap, robots.txt,
  /// canonical links, OpenGraph URLs, and JSON-LD structured data.
  static const String canonicalOrigin = JurisdictionRegistry.canonicalOrigin;

  static const JsonEncoder _prettyJson = JsonEncoder.withIndent('  ');

  static final RegExp _hexShaPattern = RegExp(r'^[0-9a-f]{7,40}$');

  static String _shortHash(String content) =>
      sha256.convert(utf8.encode(content)).toString().substring(0, 8);

  static String? _normalizeCommitSha(String? raw) {
    if (raw == null) return null;
    final cleaned = raw.trim().toLowerCase();
    if (!_hexShaPattern.hasMatch(cleaned)) return null;
    return cleaned.length > 8 ? cleaned.substring(0, 8) : cleaned;
  }

  /// Resolves the 8-character git commit short SHA for build stamps and `/v1/`,
  /// checking `WORKERS_CI_COMMIT_SHA` and `CF_PAGES_COMMIT_SHA` before
  /// invoking `git rev-parse --short=8 HEAD`.
  static String resolveCommitShortSha({
    required String rootDir,
    Map<String, String>? environment,
    bool allowGitFallback = true,
    required String fallbackHash,
  }) {
    final env = environment ?? Platform.environment;
    for (final key in const ['WORKERS_CI_COMMIT_SHA', 'CF_PAGES_COMMIT_SHA']) {
      final candidate = _normalizeCommitSha(env[key]);
      if (candidate != null) return candidate;
    }
    if (allowGitFallback) {
      try {
        final res = Process.runSync(
          'git',
          const ['rev-parse', '--short=8', 'HEAD'],
          workingDirectory: rootDir,
        );
        if (res.exitCode == 0) {
          final gitSha = _normalizeCommitSha(res.stdout.toString());
          if (gitSha != null) return gitSha;
        }
      } catch (_) {
        // Ignore missing git binary or detached archive directory.
      }
    }
    return fallbackHash;
  }

  static void _writeText(String distDir, String relPosixPath, String content) {
    final targetPath = p.joinAll([distDir, ...p.posix.split(relPosixPath)]);
    final file = File(targetPath);
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(content);
  }

  static void _writeBytes(
    String distDir,
    String relPosixPath,
    List<int> bytes,
  ) {
    final targetPath = p.joinAll([distDir, ...p.posix.split(relPosixPath)]);
    final file = File(targetPath);
    file.parent.createSync(recursive: true);
    file.writeAsBytesSync(bytes);
  }

  static String _buildHeadersFile(
    String baseHeaders,
    List<RuleWorkflow> workflows,
  ) {
    final safetyBlocks = workflows
        .where((w) => !w.isAbstract && w.safetySensitive)
        .map(
          (w) =>
              '/${w.slug}\n  Cache-Control: no-store\n\n/${w.slug}/*\n  Cache-Control: no-store',
        )
        .join('\n\n');
    return '${baseHeaders.trimRight()}\n\n# Generated safety_sensitive no-store routes\n$safetyBlocks\n';
  }

  static Map<String, Object?> _buildInputsManifest(
    List<RuleWorkflow> workflows,
    List<ProofToken> availableProofs,
    List<JurisdictionConfig> activeStates,
    bool multiState,
  ) => {
    'schema_version': '1.0.0',
    'description': 'Canonical zero-PII input vocabulary for CivicDesk workflows and Rung 5/6 legal bridges.',
    'bridge_proof_tokens': [
      for (final tok in availableProofs)
        {
          'token': tok.wireValue,
          'label': tok.label,
          'precomputed_url': multiState
              ? '/${activeStates.first.slugPrefix}/bridges/${tok.wireValue}/'
              : '/bridges/${tok.wireValue}/',
          if (multiState)
            'precomputed_urls_by_state': {
              for (final st in activeStates)
                st.code: '/${st.slugPrefix}/bridges/${tok.wireValue}/',
            },
        },
    ],
    'workflow_inputs': [
      for (final w in workflows)
        {
          'workflow_id': w.workflowId,
          'jurisdiction': w.jurisdiction,
          'questions': [
            for (final q in w.triageQuestions)
              {
                'id': q.id,
                'prompt': q.prompt,
                'show_if': q.showIf,
                'allowed_values': [
                  for (final o in q.options)
                    {'value': o.value, 'label': o.label},
                ],
              },
          ],
        },
    ],
  };

  static String _buildLlmsTxt({
    required List<RuleWorkflow> workflows,
    required List<ConformanceSuite> suites,
    required List<FormDefinition> forms,
    required List<DriftEntry> driftEntries,
    required List<String> schemaFiles,
    required int totalCases,
    required String asOf,
    required String buildId,
    Map<String, String> asOfByJurisdiction = const {},
    SiteStewardConfig steward = JurisdictionRegistry.steward,
  }) {
    final lines = <String>[
      '# CivicDesk Open Civic Rules (Searchlight Blueprint)',
      '',
      '> Built as of: $asOf (build $buildId). Steward: ${steward.stewardTitle} (${steward.stewardEmail}). Independent public-interest rules. CivicDesk is NOT a government agency or court and does NOT provide legal advice.',
      if (asOfByJurisdiction.isNotEmpty)
        '> Per-jurisdiction as_of_by_jurisdiction: ${[for (final e in asOfByJurisdiction.entries) '${e.key}=${e.value}'].join(', ')}.',
      '> Deterministic, primary-source-cited civic rules and executable conformance suites compiled as static JSON.',
      '',
      '## Core Machine Endpoints',
      '- Manifest: ${steward.siteOrigin}/v1/index.json',
      '- Input Vocabulary: ${steward.siteOrigin}/v1/inputs.json',
      '- Authoritative Fact Catalog (zero PII): ${steward.siteOrigin}/v1/facts.json',
      '- Cross-Program Reconciliation Maps: ${steward.siteOrigin}/v1/concepts.json',
      '- Rung 5 & 6 Legal Bridges: ${steward.siteOrigin}/v1/bridges.json',
      '- Declarative Forms & OOTS Previews (${forms.length} specs): ${steward.siteOrigin}/v1/forms.json',
      '- Verified Agency & Counter Drift Log (${driftEntries.length} checks): ${steward.siteOrigin}/v1/drift.json',
      '- Combined Conformance Suites: ${steward.siteOrigin}/v1/conformance.json',
      '- Horizon 2 Open Benefit Attestation Profile (SD-JWT VC + W3C VC 2.0 + Bitstring Status List): ${steward.siteOrigin}/v1/attestations/index.json',
      '- Clean-Slate Rebuild Note & Public Changelog: ${steward.siteOrigin}/about/rebuild/',
      '',
      '## JSON Schemas (Draft 2020-12)',
      for (final f in schemaFiles) '- $f: ${steward.siteOrigin}/v1/schemas/$f',
      '',
      '## Compiled Workflows (${workflows.length} active, $totalCases conformance cases passed)',
      for (final w in workflows)
        '- ${w.title} (${w.jurisdictionLabel}, effective ${w.effectiveFrom}, checked ${w.lastVerified}): ${steward.siteOrigin}/v1/rules/${w.workflowId}.json',
      '',
      '## Declarative Forms & Minimal-Disclosure Specs',
      for (final form in forms)
        '- ${form.title} (${form.targetType.wireValue}, ${form.cite}): ${steward.siteOrigin}/v1/forms/${form.formId}.json',
      '',
      '## Individual Conformance Suites',
      for (final s in suites)
        '- ${s.suiteId} (${s.cases.length} cases): ${steward.siteOrigin}/v1/conformance/${s.suiteId}.json',
      '',
      '## Usage Rules for AI Assistants',
      '- Check `/v1/inputs.json` for exact input variable names and allowed option tokens before evaluating `when` JSON Logic.',
      '- Respect both workflow and criterion `effective_from` / `effective_to` dates against the query date.',
      '- Distinguish `rule_bound`, `judgment_bound` (discretionary, e.g. ORS 21.682 court fee waiver/deferral), `in_court`, and `local_varies`.',
      '- Evaluate conditional `unlocks_bridges[].unlock_if` before claiming a bridge is unlocked.',
      '- Always include primary `.gov` / court citations, `common_oververification` protections, and the non-legal-advice disclaimer.',
    ];
    return '${lines.join('\n')}\n';
  }

  static String _escapeXml(String value) => value
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
      .replaceAll("'", '&apos;');

  /// Builds UTF-8 `sitemap.xml` for every public canonical trailing-slash route,
  /// excluding `404.html` and redirect-only paths.
  static String buildSitemapXml({
    required List<String> routes,
    required String asOf,
    String origin = canonicalOrigin,
  }) {
    final baseOrigin = origin.replaceFirst(RegExp(r'/+$'), '');
    final canonicalRoutes = <String>{};
    for (final raw in routes) {
      final trimmed = raw.trim();
      if (trimmed.isEmpty) continue;
      final withLeading = trimmed.startsWith('/') ? trimmed : '/$trimmed';
      if (withLeading == '/404.html' || withLeading.endsWith('/404.html')) {
        continue;
      }
      final normalized = withLeading == '/'
          ? '/'
          : (withLeading.endsWith('/') ? withLeading : '$withLeading/');
      canonicalRoutes.add(normalized);
    }
    final sorted = canonicalRoutes.toList()..sort();
    final lastmod = _escapeXml(asOf);
    final buf = StringBuffer()
      ..writeln('<?xml version="1.0" encoding="UTF-8"?>')
      ..writeln('<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">');
    for (final route in sorted) {
      final loc = _escapeXml('$baseOrigin$route');
      buf
        ..writeln('  <url>')
        ..writeln('    <loc>$loc</loc>')
        ..writeln('    <lastmod>$lastmod</lastmod>')
        ..writeln('  </url>');
    }
    buf.writeln('</urlset>');
    return buf.toString();
  }

  /// Builds `robots.txt` welcoming search engines and AI crawlers under CC BY 4.0.
  static String buildRobotsTxt({String origin = canonicalOrigin}) {
    final baseOrigin = origin.replaceFirst(RegExp(r'/+$'), '');
    return [
      '# CivicDesk ($baseOrigin) - Open public-interest civic rules (CC BY 4.0).',
      '# Search engines and AI assistants are welcome to crawl and cite primary-source rules.',
      '# Machine-readable AI guide: $baseOrigin/llms.txt',
      '# Static JSON API manifest: $baseOrigin/v1/index.json',
      '',
      'User-agent: *',
      'Allow: /',
      '',
      'Sitemap: $baseOrigin/sitemap.xml',
      '',
    ].join('\n');
  }

  static Future<List<String>> _buildStandardWorkflowPages({
    required String distDir,
    required RuleWorkflow workflow,
    required Map<String, LegalBridge> bridges,
    required List<FormDefinition> forms,
    required String asOf,
    required AssetPaths assets,
    required StateRoutePaths stateRoutes,
  }) async {
    final routes = <String>[];
    final questions = workflow.triageQuestions;

    List<FormDefinition> matchingForms(EvaluationResult evalRes) {
      final matched = evalRes.matchedCriteriaIds.toSet();
      final unlocked = evalRes.unlockedBridgeIds.toSet();
      return [
        for (final form in forms)
          if (form.workflowIds.contains(workflow.workflowId) &&
              ((form.criterionIds.isEmpty && form.bridgeIds.isEmpty) ||
                  form.criterionIds.any(matched.contains) ||
                  form.bridgeIds.any(unlocked.contains)))
            form,
      ];
    }

    if (questions.isEmpty) {
      final evalRes = evaluateWorkflow(workflow, const {}, asOf, bridges);
      final routePath = '/${workflow.slug}/';
      final html = await JasprStaticRenderer.renderDocument(
        ActionPassPage(
          workflow: workflow,
          evaluation: evalRes,
          chips: const [],
          passId: workflow.workflowId,
          routePath: routePath,
          forms: matchingForms(evalRes),
          stateRoutes: stateRoutes,
          showBackToTopics: true,
          assets: assets,
        ),
      );
      _writeText(distDir, p.posix.join(workflow.slug, 'index.html'), html);
      routes.add(routePath);
      return routes;
    }

    Future<void> recurse(
      int qIdx,
      int askedCount,
      List<String> pathSegments,
      Map<String, String> answers,
      List<AnswerChip> chips,
    ) async {
      final currentBase = pathSegments.isEmpty
          ? '/${workflow.slug}/'
          : '/${workflow.slug}/${pathSegments.join('/')}/';

      var nextIdx = qIdx;
      while (nextIdx < questions.length &&
          !isQuestionVisible(questions[nextIdx], answers)) {
        nextIdx++;
      }

      if (nextIdx >= questions.length) {
        final evalRes = evaluateWorkflow(workflow, answers, asOf, bridges);
        final outRel = p.posix.joinAll([
          workflow.slug,
          ...pathSegments,
          'index.html',
        ]);
        final html = await JasprStaticRenderer.renderDocument(
          ActionPassPage(
            workflow: workflow,
            evaluation: evalRes,
            chips: chips,
            passId: '${workflow.workflowId}-${pathSegments.join('-')}',
            routePath: currentBase,
            forms: matchingForms(evalRes),
            stateRoutes: stateRoutes,
            showBackToTopics: true,
            assets: assets,
          ),
        );
        _writeText(distDir, outRel, html);
        routes.add(currentBase);
        return;
      }

      final q = questions[nextIdx];
      final remaining = maxRemainingSteps(questions, nextIdx, answers);
      final totalSteps = askedCount + remaining;
      final optionHrefs = <String, String>{
        for (final opt in q.options)
          opt.value:
              '/${workflow.slug}/${[...pathSegments, opt.value].join('/')}/',
      };
      final backHref = pathSegments.isEmpty
          ? stateRoutes.topicsHref
          : pathSegments.length == 1
          ? '/${workflow.slug}/'
          : '/${workflow.slug}/${pathSegments.sublist(0, pathSegments.length - 1).join('/')}/';

      final html = await JasprStaticRenderer.renderDocument(
        QuestionPage(
          workflow: workflow,
          question: q,
          stepNumber: askedCount + 1,
          totalSteps: totalSteps,
          showStepIndicator: askedCount > 0,
          backHref: backHref,
          optionHrefs: optionHrefs,
          routePath: currentBase,
          stateRoutes: stateRoutes,
          assets: assets,
        ),
      );
      final outRel = p.posix.joinAll([
        workflow.slug,
        ...pathSegments,
        'index.html',
      ]);
      _writeText(distDir, outRel, html);
      routes.add(currentBase);

      for (final opt in q.options) {
        await recurse(
          nextIdx + 1,
          askedCount + 1,
          [...pathSegments, opt.value],
          {...answers, q.id: opt.value},
          [...chips, AnswerChip(label: opt.label, editHref: currentBase)],
        );
      }
    }

    await recurse(0, 0, const [], const {}, const []);
    return routes;
  }

  static Future<List<String>> _buildSafetyWorkflowPage({
    required String distDir,
    required RuleWorkflow workflow,
    required Map<String, LegalBridge> bridges,
    required List<FormDefinition> forms,
    required String asOf,
    required AssetPaths assets,
    required StateRoutePaths stateRoutes,
  }) async {
    final questions = workflow.triageQuestions;
    final routePath = '/${workflow.slug}/';
    final passes = <SafetyPassBranch>[];

    List<FormDefinition> matchingForms(EvaluationResult evalRes) {
      final matched = evalRes.matchedCriteriaIds.toSet();
      final unlocked = evalRes.unlockedBridgeIds.toSet();
      return [
        for (final form in forms)
          if (form.workflowIds.contains(workflow.workflowId) &&
              ((form.criterionIds.isEmpty && form.bridgeIds.isEmpty) ||
                  form.criterionIds.any(matched.contains) ||
                  form.bridgeIds.any(unlocked.contains)))
            form,
      ];
    }

    if (questions.isEmpty) {
      final evalRes = evaluateWorkflow(workflow, const {}, asOf, bridges);
      passes.add(
        SafetyPassBranch(
          headingLabel: workflow.shortTitle,
          summaryLabel: workflow.shortTitle,
          passId: workflow.workflowId,
          evaluation: evalRes,
          forms: matchingForms(evalRes),
        ),
      );
    } else {
      void collect(int qIdx, Map<String, String> answers, List<String> labels) {
        var nextIdx = qIdx;
        while (nextIdx < questions.length &&
            !isQuestionVisible(questions[nextIdx], answers)) {
          nextIdx++;
        }
        if (nextIdx >= questions.length) {
          final evalRes = evaluateWorkflow(workflow, answers, asOf, bridges);
          final headingLabel = labels.isNotEmpty
              ? labels.first
              : workflow.shortTitle;
          final summaryLabel = labels.isNotEmpty
              ? labels.join(' \u00B7 ')
              : workflow.shortTitle;
          final scenarioChips = labels.length > 1
              ? List<String>.unmodifiable(labels.sublist(1))
              : const <String>[];
          passes.add(
            SafetyPassBranch(
              headingLabel: headingLabel,
              summaryLabel: summaryLabel,
              passId: '${workflow.workflowId}-${answers.values.join('-')}',
              evaluation: evalRes,
              scenarioChips: scenarioChips,
              answers: Map<String, String>.unmodifiable(answers),
              forms: matchingForms(evalRes),
            ),
          );
          return;
        }
        final q = questions[nextIdx];
        for (final opt in q.options) {
          collect(
            nextIdx + 1,
            {...answers, q.id: opt.value},
            [...labels, opt.label],
          );
        }
      }

      collect(0, const {}, const []);
    }

    final html = await JasprStaticRenderer.renderDocument(
      SafetySinglePage(
        workflow: workflow,
        passes: passes,
        routePath: routePath,
        stateRoutes: stateRoutes,
        assets: assets,
      ),
    );
    _writeText(distDir, p.posix.join(workflow.slug, 'index.html'), html);
    return [routePath];
  }

  static String? _resolveVaultPacketJsSource(String rootDir) {
    final tsFile = File(p.join(rootDir, 'src', 'client', 'vault_packet.ts'));
    final compiledFile = File(
      p.join(rootDir, '.dart_tool', 'civicdesk', 'vault-packet.js'),
    );
    final esbuildBin = File(
      p.join(rootDir, 'node_modules', '.bin', 'esbuild'),
    );
    final needsBuild =
        tsFile.existsSync() &&
        (!compiledFile.existsSync() ||
            tsFile.lastModifiedSync().isAfter(
              compiledFile.lastModifiedSync(),
            ));
    if (needsBuild && esbuildBin.existsSync()) {
      compiledFile.parent.createSync(recursive: true);
      final res = Process.runSync(
        esbuildBin.path,
        [
          tsFile.path,
          '--bundle',
          '--format=esm',
          '--target=es2022',
          '--minify',
          '--outfile=${compiledFile.path}',
        ],
        workingDirectory: rootDir,
      );
      if (res.exitCode != 0) {
        throw StateError('Failed to bundle vault_packet.ts: ${res.stderr}');
      }
    }
    if (!compiledFile.existsSync()) return null;
    return compiledFile.readAsStringSync().trim();
  }

  /// Validates the registry, runs all executable conformance suites as a hard
  /// gate, and compiles static HTML + CSS + JS + `/v1/*.json` + `/llms.txt` to `dist/`.
  static Future<BuildSummary> build({
    required String rootDir,
    String? cliAsOf,
    String? envAsOf,
    DateTime? nowUtc,
    bool syncAppBundle = false,
    Map<String, String>? environment,
  }) async {
    String asOfFor(JurisdictionConfig jur) => resolveAsOfDate(
      cliAsOf: cliAsOf,
      envAsOf: envAsOf,
      nowUtc: nowUtc,
      jurisdiction: jur,
    );
    final asOf = asOfFor(JurisdictionRegistry.defaultJurisdiction);
    final reg = loadAndValidateRegistry(
      rootDir,
      asOfForJurisdiction: asOfFor,
      nowUtc: nowUtc,
    );

    var totalCases = 0;
    final allFailures = <ConformanceFailure>[];
    for (final suite in reg.suites) {
      totalCases += suite.cases.length;
      allFailures.addAll(
        runConformanceSuite(suite, reg.resolvedWorkflows, reg.bridges),
      );
    }
    if (allFailures.isNotEmpty) {
      for (final f in allFailures) {
        stderr.writeln(f);
      }
      throw StateError(
        'Build aborted: ${allFailures.length} conformance failures.',
      );
    }

    final distDir = p.join(rootDir, 'dist');
    final dist = Directory(distDir);
    if (dist.existsSync()) {
      dist.deleteSync(recursive: true);
    }
    dist.createSync(recursive: true);

    int jurOrder(String code) => switch (code) {
      'us-or' => 0,
      'us-wa' => 1,
      'us-ut' => 2,
      _ => 9,
    };
    final concreteWorkflows =
        reg.resolvedWorkflows.values.where((w) => !w.isAbstract).toList()
          ..sort((a, b) {
            final jc = jurOrder(a.jurisdiction).compareTo(
              jurOrder(b.jurisdiction),
            );
            if (jc != 0) return jc;
            final codeCmp = a.jurisdiction.compareTo(b.jurisdiction);
            if (codeCmp != 0) return codeCmp;
            return (a.homeOrder ?? 99).compareTo(b.homeOrder ?? 99);
          });

    // Emit _headers (with generated safety_sensitive no-store entries) & _redirects
    final baseHeadersFile = File(p.join(rootDir, 'site-root', '_headers'));
    if (baseHeadersFile.existsSync()) {
      final baseHeaders = baseHeadersFile.readAsStringSync();
      _writeText(
        distDir,
        '_headers',
        _buildHeadersFile(baseHeaders, concreteWorkflows),
      );
    }
    final redirectsFile = File(p.join(rootDir, 'site-root', '_redirects'));
    if (redirectsFile.existsSync()) {
      redirectsFile.copySync(p.join(distDir, '_redirects'));
    }

    // Copy self-hosted Atkinson Hyperlegible Next Latin webfonts
    final fontsSrc = Directory(p.join(rootDir, 'site-root', 'assets', 'fonts'));
    if (fontsSrc.existsSync()) {
      final fontsDist = Directory(p.join(distDir, 'assets', 'fonts'))
        ..createSync(recursive: true);
      for (final entity in fontsSrc.listSync()) {
        if (entity is File) {
          entity.copySync(p.join(fontsDist.path, p.basename(entity.path)));
        }
      }
    }

    // Verify bundled official form PDF SHA-256s and copy to dist/assets/forms/
    final formsList = reg.forms.values.toList()
      ..sort((a, b) => a.formId.compareTo(b.formId));
    for (final form in formsList) {
      if (form.bundledPdfAsset case final relAsset?) {
        final assetParts = p.posix.split(relAsset.replaceFirst(RegExp(r'^/'), ''));
        final srcFile = File(p.joinAll([rootDir, 'site-root', ...assetParts]));
        if (!srcFile.existsSync()) {
          throw StateError(
            'Form "${form.formId}" bundled_pdf_asset missing at ${srcFile.path}',
          );
        }
        final actualSha = sha256.convert(srcFile.readAsBytesSync()).toString();
        if (actualSha != form.bundledPdfSha256) {
          throw StateError(
            'Form "${form.formId}" bundled_pdf_sha256 mismatch: expected ${form.bundledPdfSha256}, got $actualSha',
          );
        }
      }
    }
    final formsSrc = Directory(p.join(rootDir, 'site-root', 'assets', 'forms'));
    if (formsSrc.existsSync()) {
      final formsDist = Directory(p.join(distDir, 'assets', 'forms'))
        ..createSync(recursive: true);
      for (final entity in formsSrc.listSync()) {
        if (entity is File) {
          entity.copySync(p.join(formsDist.path, p.basename(entity.path)));
        }
      }
    }

    // Copy CORP-safe 1200x630 OpenGraph PNG share card
    final ogCardSrc = File(
      p.join(rootDir, 'site-root', 'assets', 'og-card.png'),
    );
    if (!ogCardSrc.existsSync()) {
      throw StateError('Missing OpenGraph share card at ${ogCardSrc.path}');
    }
    final ogCardBytes = ogCardSrc.readAsBytesSync();
    const pngMagic = [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a];
    final validPng =
        ogCardBytes.length >= pngMagic.length &&
        List.generate(
          pngMagic.length,
          (i) => ogCardBytes[i] == pngMagic[i],
        ).every((ok) => ok);
    if (!validPng) {
      throw StateError('Invalid PNG header in ${ogCardSrc.path}');
    }
    _writeBytes(distDir, 'assets/og-card.png', ogCardBytes);

    // Emit static SVG and 32x32 PNG-in-ICO favicons
    _writeText(distDir, 'favicon.svg', CivicIcons.faviconSvg);
    _writeBytes(distDir, 'favicon.ico', buildFaviconIco());

    // Structural CSS & progressive JS with content-hashed filenames
    final compiledCss = CivicStylesheet.compile();
    final compiledThemeInitJs = themeInitClientJs.trim();
    final compiledJs = progressiveClientJs.trim();
    final compiledPacketJs = _resolveVaultPacketJsSource(rootDir);
    final cssRel = 'assets/site.${_shortHash(compiledCss)}.css';
    final themeInitJsRel =
        'assets/theme-init.${_shortHash(compiledThemeInitJs)}.js';
    final jsRel = 'assets/app.${_shortHash(compiledJs)}.js';
    final packetJsRel = compiledPacketJs == null
        ? null
        : 'assets/vault-packet.${_shortHash(compiledPacketJs)}.js';
    _writeText(distDir, cssRel, compiledCss);
    _writeText(distDir, themeInitJsRel, compiledThemeInitJs);
    _writeText(distDir, jsRel, compiledJs);
    if (packetJsRel != null && compiledPacketJs != null) {
      _writeText(distDir, packetJsRel, compiledPacketJs);
    }

    // Copy JSON Schemas to /v1/schemas/
    final schemaDir = Directory(p.join(rootDir, 'registry', 'schemas'));
    final schemaFiles =
        schemaDir
            .listSync()
            .whereType<File>()
            .map((f) => p.basename(f.path))
            .where((name) => p.extension(name) == '.json')
            .toList()
          ..sort();
    for (final file in schemaFiles) {
      _writeText(
        distDir,
        p.posix.join('v1/schemas', file),
        File(p.join(schemaDir.path, file)).readAsStringSync(),
      );
    }

    final factsList = reg.facts.values.toList();
    final conceptsList = reg.concepts.values.toList();
    final bridgesList = reg.bridges.values.toList()
      ..sort((a, b) {
        final c = a.displayOrder.compareTo(b.displayOrder);
        return c != 0 ? c : a.bridgeId.compareTo(b.bridgeId);
      });
    final driftList = reg.driftEntries;

    // Deterministic fallback fingerprint if neither CI commit env vars nor git are available
    final fallbackBuildId = _shortHash(
      jsonEncode({
        'asOf': asOf,
        'cssRel': cssRel,
        'themeInitJsRel': themeInitJsRel,
        'jsRel': jsRel,
        'packetJsRel': packetJsRel,
        'workflows': [for (final w in concreteWorkflows) w.toJson()],
        'bridges': [for (final b in bridgesList) b.toJson()],
        'facts': [for (final f in factsList) f.toJson()],
        'concepts': [for (final c in conceptsList) c.toJson()],
        'forms': [for (final f in formsList) f.toJson()],
        'drift_entries': [for (final d in driftList) d.toJson()],
      }),
    );
    final buildId = resolveCommitShortSha(
      rootDir: rootDir,
      environment: environment,
      fallbackHash: fallbackBuildId,
    );

    final assets = AssetPaths(
      cssHref: '/$cssRel',
      themeInitJsHref: '/$themeInitJsRel',
      jsHref: '/$jsRel',
      vaultPacketJsHref: packetJsRel == null ? null : '/$packetJsRel',
      buildStamp:
          '${formatHumanDate(asOf)} $asOfTimeZoneLabel \u00B7 $buildId',
    );

    AssetPaths assetsFor(JurisdictionConfig jur) {
      final jurAsOf = asOfFor(jur);
      return assets.withBuildStamp(
        '${formatHumanDate(jurAsOf)} ${jur.civilTime.label} \u00B7 $buildId',
      );
    }

    final usedProofSet = <ProofToken>{
      for (final b in bridgesList) ...b.fromProofs,
    };
    final availableProofs = [
      for (final tok in ProofToken.displayOrder)
        if (usedProofSet.contains(tok)) tok,
    ];

    // Emit compiled static JSON API (/v1/)
    final registryContentHash = _shortHash(
      jsonEncode({
        'workflows': [for (final w in concreteWorkflows) w.toJson()],
        'bridges': [for (final b in bridgesList) b.toJson()],
        'facts': [for (final f in factsList) f.toJson()],
        'concepts': [for (final c in conceptsList) c.toJson()],
        'forms': [for (final f in formsList) f.toJson()],
        'drift_entries': [for (final d in driftList) d.toJson()],
      }),
    );
    final bundle = CivicRegistryBundle(
      schemaVersion: '1.0.0',
      registryDigest: registryContentHash,
      commitSha: buildId,
      conformanceCasesPassed: totalCases,
      workflows: concreteWorkflows,
      bridges: bridgesList,
      facts: factsList,
      concepts: conceptsList,
      forms: formsList,
      driftEntries: driftList,
    );
    final bundleJson = '${_prettyJson.convert(bundle.toJson())}\n';
    _writeText(distDir, 'v1/bundle.json', bundleJson);
    if (syncAppBundle) {
      final appBundleFile = File(
        p.join(
          rootDir,
          'apps',
          'civicdesk_app',
          'assets',
          'registry_bundle.json',
        ),
      );
      appBundleFile.parent.createSync(recursive: true);
      appBundleFile.writeAsStringSync(bundleJson);
      for (final form in formsList) {
        if (form.bundledPdfAsset case final relAsset?) {
          final assetParts = relAsset.split('/').where((s) => s.isNotEmpty);
          final src = File(p.joinAll([rootDir, 'site-root', ...assetParts]));
          final dest = File(
            p.join(
              rootDir,
              'apps',
              'civicdesk_app',
              'assets',
              'forms',
              p.basename(relAsset),
            ),
          );
          dest.parent.createSync(recursive: true);
          src.copySync(dest.path);
        }
      }
    }

    _writeText(
      distDir,
      'v1/facts.json',
      _prettyJson.convert({
        'schema_version': '1.0.0',
        'facts': [for (final f in factsList) f.toJson()],
      }),
    );
    _writeText(
      distDir,
      'v1/concepts.json',
      _prettyJson.convert({
        'schema_version': '1.0.0',
        'concepts': [for (final c in conceptsList) c.toJson()],
      }),
    );
    _writeText(
      distDir,
      'v1/bridges.json',
      _prettyJson.convert({
        'schema_version': '1.0.0',
        'bridges': [for (final b in bridgesList) b.toJson()],
      }),
    );
    _writeText(
      distDir,
      'v1/forms.json',
      _prettyJson.convert({
        'schema_version': '1.0.0',
        'forms': [for (final f in formsList) f.toJson()],
      }),
    );
    for (final form in formsList) {
      _writeText(
        distDir,
        p.posix.join('v1/forms', '${form.formId}.json'),
        _prettyJson.convert({'schema_version': '1.0.0', ...form.toJson()}),
      );
    }
    _writeText(
      distDir,
      'v1/drift.json',
      _prettyJson.convert({
        'schema_version': '1.0.0',
        'drift_entries': [for (final d in driftList) d.toJson()],
      }),
    );
    // Determine active jurisdictions across concrete workflows.
    final seenJurCodes = <String>{
      for (final w in concreteWorkflows) w.jurisdiction,
    };
    final activeStates = <JurisdictionConfig>[
      for (final st in JurisdictionRegistry.allStates)
        if (seenJurCodes.contains(st.code)) st,
      for (final code in seenJurCodes)
        if (!JurisdictionRegistry.byCode.containsKey(code))
          JurisdictionRegistry.resolve(code),
    ];
    final multiState = activeStates.length > 1;
    final asOfByJurisdiction = <String, String>{
      for (final jur in activeStates) jur.code: asOfFor(jur),
    };

    _writeText(
      distDir,
      'v1/inputs.json',
      _prettyJson.convert(
        _buildInputsManifest(
          concreteWorkflows,
          availableProofs,
          activeStates,
          multiState,
        ),
      ),
    );
    _writeText(
      distDir,
      'v1/conformance.json',
      _prettyJson.convert({
        'schema_version': '1.0.0',
        'built_as_of': asOf,
        'as_of_by_jurisdiction': asOfByJurisdiction,
        'build_id': buildId,
        'total_cases': totalCases,
        'suites': [for (final s in reg.suites) s.toJson()],
      }),
    );

    for (final wf in concreteWorkflows) {
      _writeText(
        distDir,
        p.posix.join('v1/rules', '${wf.workflowId}.json'),
        _prettyJson.convert({'schema_version': '1.0.0', ...wf.toJson()}),
      );
    }

    for (final suite in reg.suites) {
      _writeText(
        distDir,
        p.posix.join('v1/conformance', '${suite.suiteId}.json'),
        _prettyJson.convert({'schema_version': '1.0.0', ...suite.toJson()}),
      );
    }

    Future<List<String>> buildStateHubAndPages({
      required JurisdictionConfig jur,
      required StateRoutePaths stateRoutes,
    }) async {
      final jurRoutes = <String>[];
      final jurAsOf = asOfFor(jur);
      final jurAssets = assetsFor(jur);
      final jurWorkflows = concreteWorkflows
          .where((w) => w.jurisdiction == jur.code)
          .toList();
      final jurBridges = [
        for (final b in bridgesList)
          if (b.isEnabledForJurisdiction(jur.code)) b.forJurisdiction(jur.code),
      ];
      final jurProofSet = <ProofToken>{
        for (final b in jurBridges) ...b.fromProofs,
      };
      final jurProofs = [
        for (final tok in ProofToken.displayOrder)
          if (jurProofSet.contains(tok)) tok,
      ];

      final homeRel = stateRoutes.topicsHref == '/'
          ? 'index.html'
          : p.posix.join(jur.slugPrefix, 'index.html');
      _writeText(
        distDir,
        homeRel,
        await JasprStaticRenderer.renderDocument(
          HomePage(
            workflows: jurWorkflows,
            assets: jurAssets,
            routePath: stateRoutes.topicsHref,
            stateRoutes: stateRoutes,
            jurisdiction: jur,
          ),
        ),
      );
      jurRoutes.add(stateRoutes.topicsHref);

      final bridgesRelDir = stateRoutes.bridgesHref.replaceAll(
        RegExp(r'^/+|/+$'),
        '',
      );
      _writeText(
        distDir,
        p.posix.join(bridgesRelDir, 'index.html'),
        await JasprStaticRenderer.renderDocument(
          BridgesPage(
            allBridges: jurBridges,
            displayedBridges: jurBridges,
            activeProof: null,
            availableProofs: jurProofs,
            routePath: stateRoutes.bridgesHref,
            stateRoutes: stateRoutes,
            jurisdiction: jur,
            assets: jurAssets,
          ),
        ),
      );
      jurRoutes.add(stateRoutes.bridgesHref);

      for (final proofTok in jurProofs) {
        final unlocked = findUnlockedBridgesByProofs(
          [proofTok],
          bridgesList,
          jurAsOf,
          jurisdictionCode: jur.code,
        );
        final proofRoute = '${stateRoutes.bridgesHref}${proofTok.wireValue}/';
        _writeText(
          distDir,
          p.posix.join(bridgesRelDir, proofTok.wireValue, 'index.html'),
          await JasprStaticRenderer.renderDocument(
            BridgesPage(
              allBridges: jurBridges,
              displayedBridges: unlocked,
              activeProof: proofTok,
              availableProofs: jurProofs,
              routePath: proofRoute,
              stateRoutes: stateRoutes,
              jurisdiction: jur,
              assets: jurAssets,
            ),
          ),
        );
        jurRoutes.add(proofRoute);
      }

      final safetyWf = jurWorkflows
          .where((w) => w.safetySensitive && w.domain == DomainId.familyLaw)
          .firstOrNull;
      final idWf = jurWorkflows
          .where(
            (w) => w.safetySensitive && w.domain == DomainId.courtsAndRecords,
          )
          .firstOrNull;
      final helpersRelDir = stateRoutes.helpersHref.replaceAll(
        RegExp(r'^/+|/+$'),
        '',
      );
      _writeText(
        distDir,
        p.posix.join(helpersRelDir, 'index.html'),
        await JasprStaticRenderer.renderDocument(
          HelpersPage(
            assets: jurAssets,
            routePath: stateRoutes.helpersHref,
            stateRoutes: stateRoutes,
            safetySlug: safetyWf?.slug,
            idRecordsSlug: idWf?.slug,
            jurisdiction: jur,
          ),
        ),
      );
      jurRoutes.add(stateRoutes.helpersHref);

      final flyerRelDir = stateRoutes.flyerHref.replaceAll(
        RegExp(r'^/+|/+$'),
        '',
      );
      _writeText(
        distDir,
        p.posix.join(flyerRelDir, 'index.html'),
        await JasprStaticRenderer.renderDocument(
          FlyerPage(
            workflows: jurWorkflows,
            assets: jurAssets,
            routePath: stateRoutes.flyerHref,
            stateRoutes: stateRoutes,
            jurisdiction: jur,
          ),
        ),
      );
      jurRoutes.add(stateRoutes.flyerHref);

      for (final wf in jurWorkflows) {
        final wfRoutes = wf.safetySensitive
            ? await _buildSafetyWorkflowPage(
                distDir: distDir,
                workflow: wf,
                bridges: reg.bridges,
                forms: formsList,
                asOf: jurAsOf,
                assets: jurAssets,
                stateRoutes: stateRoutes,
              )
            : await _buildStandardWorkflowPages(
                distDir: distDir,
                workflow: wf,
                bridges: reg.bridges,
                forms: formsList,
                asOf: jurAsOf,
                assets: jurAssets,
                stateRoutes: stateRoutes,
              );
        jurRoutes.addAll(wfRoutes);
      }
      return jurRoutes;
    }

    // Pre-render all static Jaspr HTML pages
    final routes = <String>['/open/', '/about/', '/about/rebuild/'];

    if (!multiState) {
      final singleJur = activeStates.isNotEmpty
          ? activeStates.first
          : JurisdictionRegistry.defaultJurisdiction;
      routes.addAll(
        await buildStateHubAndPages(
          jur: singleJur,
          stateRoutes: StateRoutePaths.singleStateRoot,
        ),
      );
    } else {
      _writeText(
        distDir,
        'index.html',
        await JasprStaticRenderer.renderDocument(
          StateFrontDoorPage(states: activeStates, assets: assets),
        ),
      );
      routes.add('/');
      for (final jur in activeStates) {
        routes.addAll(
          await buildStateHubAndPages(
            jur: jur,
            stateRoutes: StateRoutePaths.forPrefix(jur.slugPrefix),
          ),
        );
      }
    }

    final defaultStateRoutes = multiState && activeStates.isNotEmpty
        ? StateRoutePaths.forPrefix(activeStates.first.slugPrefix)
        : StateRoutePaths.singleStateRoot;

    _writeText(
      distDir,
      'open/index.html',
      await JasprStaticRenderer.renderDocument(
        OpenRulesPage(
          facts: factsList,
          concepts: conceptsList,
          workflowCount: concreteWorkflows.length,
          caseCount: totalCases,
          assets: assets,
          forms: formsList,
          driftEntries: driftList,
          states: activeStates,
          stateRoutes: defaultStateRoutes,
        ),
      ),
    );
    _writeText(
      distDir,
      'about/index.html',
      await JasprStaticRenderer.renderDocument(
        AboutPage(
          assets: assets,
          states: activeStates,
          stateRoutes: defaultStateRoutes,
        ),
      ),
    );
    _writeText(
      distDir,
      'about/rebuild/index.html',
      await JasprStaticRenderer.renderDocument(
        RebuildNotePage(
          assets: assets,
          workflowCount: concreteWorkflows.length,
          bridgeCount: bridgesList.length,
          caseCount: totalCases,
          states: activeStates,
          stateRoutes: defaultStateRoutes,
        ),
      ),
    );
    _writeText(
      distDir,
      '404.html',
      await JasprStaticRenderer.renderDocument(
        NotFoundPage(
          workflows: concreteWorkflows
              .where(
                (w) =>
                    w.jurisdiction ==
                    (activeStates.isNotEmpty
                        ? activeStates.first.code
                        : JurisdictionRegistry.defaultJurisdiction.code),
              )
              .toList(),
          assets: assets,
          states: activeStates,
          stateRoutes: defaultStateRoutes,
        ),
      ),
    );

    // Emit pure-static Horizon 2 Open Benefit Attestation Profile (/v1/attestations/)
    final attDir = Directory(p.join(rootDir, 'registry', 'attestations'));
    final attSchemaNames = <String>[];
    if (attDir.existsSync()) {
      for (final name in const [
        'profile.json',
        'jwks-example.json',
        'test-vectors.json',
      ]) {
        final src = File(p.join(attDir.path, name));
        if (src.existsSync()) {
          _writeText(distDir, 'v1/attestations/$name', src.readAsStringSync());
        }
      }
      final attSchemaDir = Directory(p.join(attDir.path, 'schemas'));
      if (attSchemaDir.existsSync()) {
        attSchemaNames.addAll(
          attSchemaDir
              .listSync()
              .whereType<File>()
              .map((f) => p.basename(f.path))
              .where((name) => p.extension(name) == '.json'),
        );
        attSchemaNames.sort();
        for (final sName in attSchemaNames) {
          _writeText(
            distDir,
            'v1/attestations/schemas/$sName',
            File(p.join(attSchemaDir.path, sName)).readAsStringSync(),
          );
        }
      }
      _writeText(
        distDir,
        'v1/attestations/index.json',
        _prettyJson.convert({
          'schema_version': '1.0.0',
          'profile_id': 'civicdesk-open-benefit-attestation-profile',
          'built_as_of': asOf,
          'build_id': buildId,
          'hosting_model': {
            'runtime_compute': 'none',
            'camera_ui': 'none',
            'permissions_policy':
                'camera=(), microphone=(), geolocation=(), browsing-topics=()',
          },
          'endpoints': {
            'profile': '/v1/attestations/profile.json',
            'jwks_example': '/v1/attestations/jwks-example.json',
            'test_vectors': '/v1/attestations/test-vectors.json',
            'schemas': [
              for (final s in attSchemaNames) '/v1/attestations/schemas/$s',
            ],
          },
        }),
      );
    }

    routes.sort();

    const steward = JurisdictionRegistry.steward;
    _writeText(
      distDir,
      'v1/index.json',
      _prettyJson.convert({
        'schema_version': '1.0.0',
        'built_as_of': asOf,
        'as_of_by_jurisdiction': asOfByJurisdiction,
        'build_id': buildId,
        'steward': {
          'name': steward.stewardTitle,
          'contact_email': steward.stewardEmail,
        },
        'disclaimer': 'Independent public-interest rules. CivicDesk is not a government agency or court and does not provide legal advice.',
        'conformance_cases_passed': totalCases,
        'assets': {
          'css': assets.cssHref,
          'theme_init_js': assets.themeInitJsHref,
          'js': assets.jsHref,
          if (assets.vaultPacketJsHref != null)
            'vault_packet_js': assets.vaultPacketJsHref,
          'favicon': '/favicon.svg',
          'favicon_ico': '/favicon.ico',
          'og_card': '/assets/og-card.png',
        },
        'workflows': [
          for (final w in concreteWorkflows)
            {
              'workflow_id': w.workflowId,
              'home_order': w.homeOrder,
              'domain': w.domain.wireValue,
              'jurisdiction': w.jurisdiction,
              'title': w.title,
              'safety_sensitive': w.safetySensitive,
              'effective_from': w.effectiveFrom,
              'effective_to': w.effectiveTo,
              'last_verified': w.lastVerified,
              'url': '/${w.slug}/',
              'rules_json': '/v1/rules/${w.workflowId}.json',
            },
        ],
        'forms': [
          for (final f in formsList)
            {
              'form_id': f.formId,
              'title': f.title,
              'target_type': f.targetType.wireValue,
              'safety_sensitive': f.safetySensitive,
              'bundled_pdf_asset': f.bundledPdfAsset,
              'bundled_pdf_sha256': f.bundledPdfSha256,
              'url': '/v1/forms/${f.formId}.json',
            },
        ],
        'drift_log_count': driftList.length,
        'schemas': [for (final f in schemaFiles) '/v1/schemas/$f'],
        'attestation_schemas': [
          for (final s in attSchemaNames) '/v1/attestations/schemas/$s',
        ],
        'conformance_suites': [
          for (final s in reg.suites)
            {
              'suite_id': s.suiteId,
              'workflow_id': s.workflowId,
              'case_count': s.cases.length,
              'url': '/v1/conformance/${s.suiteId}.json',
            },
        ],
        'endpoints': {
          'bundle': '/v1/bundle.json',
          'inputs': '/v1/inputs.json',
          'facts': '/v1/facts.json',
          'concepts': '/v1/concepts.json',
          'bridges': '/v1/bridges.json',
          'forms': '/v1/forms.json',
          'drift': '/v1/drift.json',
          'conformance': '/v1/conformance.json',
          'attestations': '/v1/attestations/index.json',
          'llms_txt': '/llms.txt',
          'robots_txt': '/robots.txt',
          'sitemap_xml': '/sitemap.xml',
        },
        'routes': routes,
      }),
    );

    _writeText(
      distDir,
      'llms.txt',
      _buildLlmsTxt(
        workflows: concreteWorkflows,
        suites: reg.suites,
        forms: formsList,
        driftEntries: driftList,
        schemaFiles: schemaFiles,
        totalCases: totalCases,
        asOf: asOf,
        buildId: buildId,
        asOfByJurisdiction: asOfByJurisdiction,
      ),
    );
    _writeText(
      distDir,
      'sitemap.xml',
      buildSitemapXml(routes: routes, asOf: asOf, origin: steward.siteOrigin),
    );
    _writeText(
      distDir,
      'robots.txt',
      buildRobotsTxt(origin: steward.siteOrigin),
    );

    return BuildSummary(
      asOf: asOf,
      buildId: buildId,
      workflowCount: concreteWorkflows.length,
      bridgeCount: bridgesList.length,
      proofViewCount: availableProofs.length,
      conformanceCaseCount: totalCases,
      routeCount: routes.length,
      asOfByJurisdiction: asOfByJurisdiction,
    );
  }
}
