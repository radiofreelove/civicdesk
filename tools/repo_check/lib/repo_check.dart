import 'dart:io';

import 'package:path/path.dart' as p;

/// A single repository hygiene or security check finding.
final class CheckFinding {
  const CheckFinding({
    required this.checkName,
    required this.path,
    required this.message,
  });

  final String checkName;
  final String path;
  final String message;

  String format() => '[$checkName] $path: $message';
}

/// Scans repository files excluding generated and cache directories.
final class Repo {
  Repo._(this.root, this.files);

  factory Repo.scan(String rootPath) {
    final rootDir = Directory(rootPath);
    if (!rootDir.existsSync()) {
      throw FileSystemException('Repository root not found', rootPath);
    }
    final files = <String>[];
    void walk(Directory dir) {
      for (final entity in dir.listSync(followLinks: false)) {
        final rel = p
            .relative(entity.path, from: rootDir.path)
            .replaceAll(r'\', '/');
        if (_ignoredPrefixes.any(
          (prefix) => rel == prefix || rel.startsWith('$prefix/'),
        )) {
          continue;
        }
        if (entity is Directory) {
          walk(entity);
        } else if (entity is File) {
          files.add(rel);
        }
      }
    }

    walk(rootDir);
    files.sort();
    return Repo._(rootDir.path, List.unmodifiable(files));
  }

  static const Set<String> _ignoredPrefixes = {
    '.git',
    '.dart_tool',
    'site/build',
    'edge/build',
    'edge/node_modules',
  };

  final String root;
  final List<String> files;

  String readFile(String relativePath) =>
      File(p.join(root, relativePath)).readAsStringSync();

  bool fileExists(String relativePath) =>
      File(p.join(root, relativePath)).existsSync();
}

/// Runs all repository checks across [repo].
List<CheckFinding> runAllChecks(Repo repo) {
  return [
    ...checkHouseStyle(repo),
    ...checkDocsIndex(repo),
    ...checkMarkdownLinks(repo),
    ...checkBannedPackagesAndImports(repo),
    ...checkWorkflowSecurity(repo),
    ...checkWikiPages(repo),
  ];
}

/// Enforces straight quotes, zero em/en dashes, and zero emoji across source and docs.
List<CheckFinding> checkHouseStyle(Repo repo) {
  const extensions = {'.md', '.dart', '.json', '.css', '.sql', '.yml', '.yaml'};
  final emojiRe = RegExp(
    r'[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}]',
    unicode: true,
  );
  final findings = <CheckFinding>[];

  for (final rel in repo.files) {
    if (!extensions.contains(p.extension(rel))) {
      continue;
    }
    if (rel == 'edge/worker/lib/src/embedded_bundle.g.dart' ||
        rel == 'edge/package-lock.json') {
      continue;
    }
    final content = repo.readFile(rel);
    if (content.contains('\u2014') || content.contains('\u2013')) {
      findings.add(
        CheckFinding(
          checkName: 'house_style',
          path: rel,
          message: 'Contains em-dash or en-dash.',
        ),
      );
    }
    if (content.contains('\u201C') ||
        content.contains('\u201D') ||
        content.contains('\u2018') ||
        content.contains('\u2019')) {
      findings.add(
        CheckFinding(
          checkName: 'house_style',
          path: rel,
          message: 'Contains curly quotes.',
        ),
      );
    }
    if (emojiRe.hasMatch(content)) {
      findings.add(
        CheckFinding(
          checkName: 'house_style',
          path: rel,
          message: 'Contains emoji.',
        ),
      );
    }
  }
  return findings;
}

/// Verifies every page under `docs/` (except `docs/README.md`) is linked in `docs/README.md`.
List<CheckFinding> checkDocsIndex(Repo repo) {
  if (!repo.fileExists('docs/README.md')) {
    return const [
      CheckFinding(
        checkName: 'docs_index',
        path: 'docs/README.md',
        message: 'Missing docs/README.md index.',
      ),
    ];
  }
  final indexText = repo.readFile('docs/README.md');
  final findings = <CheckFinding>[];
  for (final rel in repo.files) {
    if (!rel.startsWith('docs/') || !rel.endsWith('.md')) {
      continue;
    }
    if (rel == 'docs/README.md') {
      continue;
    }
    final fromDocs = rel.substring('docs/'.length);
    if (!indexText.contains('($fromDocs)')) {
      findings.add(
        CheckFinding(
          checkName: 'docs_index',
          path: rel,
          message: 'Not linked from docs/README.md.',
        ),
      );
    }
  }
  return findings;
}

/// Verifies every relative Markdown link resolves to an existing file in the repo.
List<CheckFinding> checkMarkdownLinks(Repo repo) {
  final linkRe = RegExp(r'\[[^\]]+\]\(([^)]+)\)');
  final findings = <CheckFinding>[];

  for (final rel in repo.files) {
    if (!rel.endsWith('.md')) {
      continue;
    }
    final lines = repo.readFile(rel).split('\n');
    var inFence = false;
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      if (line.trimLeft().startsWith('```')) {
        inFence = !inFence;
        continue;
      }
      if (inFence) {
        continue;
      }
      for (final m in linkRe.allMatches(line)) {
        final rawTarget = m.group(1)!.trim();
        if (rawTarget.startsWith('http://') ||
            rawTarget.startsWith('https://') ||
            rawTarget.startsWith('mailto:') ||
            rawTarget.startsWith('#')) {
          continue;
        }
        final withoutAnchor = rawTarget.split('#').first;
        if (withoutAnchor.isEmpty) {
          continue;
        }
        final resolved = p
            .normalize(p.join(p.dirname(rel), withoutAnchor))
            .replaceAll(r'\', '/');
        if (!repo.fileExists(resolved) &&
            !Directory(p.join(repo.root, resolved)).existsSync()) {
          findings.add(
            CheckFinding(
              checkName: 'markdown_links',
              path: '$rel:${i + 1}',
              message:
                  'Broken relative link "$rawTarget" (resolved "$resolved").',
            ),
          );
        }
      }
    }
  }
  return findings;
}

/// Rejects analytics/Firebase packages everywhere and `dart:io` in web/Worker targets.
List<CheckFinding> checkBannedPackagesAndImports(Repo repo) {
  const banned = [
    'firebase',
    'google_analytics',
    'mixpanel',
    'amplitude',
    'sentry',
    'crashlytics',
    'segment',
    'onesignal',
  ];
  final findings = <CheckFinding>[];

  for (final rel in repo.files) {
    if (p.basename(rel) == 'pubspec.yaml') {
      final lower = repo.readFile(rel).toLowerCase();
      for (final pkg in banned) {
        if (RegExp('(^|\\s)$pkg[_a-z0-9]*:', multiLine: true).hasMatch(lower)) {
          findings.add(
            CheckFinding(
              checkName: 'banned_packages',
              path: rel,
              message: 'References banned package "$pkg".',
            ),
          );
        }
      }
    }

    final isWorkerOrUi =
        (rel.startsWith('packages/civicdesk_ui/lib/') ||
            rel.startsWith('edge/worker/lib/') ||
            rel.startsWith('edge/worker/bin/')) &&
        rel.endsWith('.dart');
    if (isWorkerOrUi && repo.readFile(rel).contains("'dart:io'")) {
      findings.add(
        CheckFinding(
          checkName: 'banned_imports',
          path: rel,
          message: 'Uses dart:io in a browser/Worker-compiled target.',
        ),
      );
    }
  }
  return findings;
}

/// Enforces least-privilege permissions, persist-credentials: false, and full SHA action pins.
List<CheckFinding> checkWorkflowSecurity(Repo repo) {
  final usesRe = RegExp(r'^\s*(?:-\s*)?uses:\s*(\S+)');
  final shaPinRe = RegExp(r'@[0-9a-f]{40}(?:[0-9a-f]{24})?$');
  final findings = <CheckFinding>[];

  for (final rel in repo.files) {
    if (!rel.startsWith('.github/workflows/') || !rel.endsWith('.yml')) {
      continue;
    }
    final content = repo.readFile(rel);
    if (!RegExp(r'^permissions:', multiLine: true).hasMatch(content)) {
      findings.add(
        CheckFinding(
          checkName: 'workflow_security',
          path: rel,
          message: 'Missing top-level permissions block.',
        ),
      );
    }
    if (content.contains('actions/checkout@') &&
        !content.contains('persist-credentials: false')) {
      findings.add(
        CheckFinding(
          checkName: 'workflow_security',
          path: rel,
          message: 'actions/checkout must set persist-credentials: false.',
        ),
      );
    }
    final lines = content.split('\n');
    for (var i = 0; i < lines.length; i++) {
      final match = usesRe.firstMatch(lines[i]);
      if (match != null) {
        final target = match.group(1)!;
        if (!shaPinRe.hasMatch(target)) {
          findings.add(
            CheckFinding(
              checkName: 'workflow_security',
              path: '$rel:${i + 1}',
              message: 'Action "$target" must be pinned to a full commit SHA.',
            ),
          );
        }
      }
    }
  }
  return findings;
}

/// Checks wiki structure and exports pages with absolute repository URLs.
List<CheckFinding> checkWikiPages(Repo repo) {
  final findings = <CheckFinding>[];
  for (final req in ['wiki/Home.md', 'wiki/_Sidebar.md', 'wiki/_Footer.md']) {
    if (!repo.fileExists(req)) {
      findings.add(
        CheckFinding(
          checkName: 'wiki',
          path: req,
          message: 'Required wiki file missing.',
        ),
      );
    }
  }
  return findings;
}

/// Rewrites relative links in `wiki/` pages for pushing to `.wiki.git`.
Map<String, String> exportWikiPages(
  Repo repo, {
  required String repositoryUrl,
  String branch = 'main',
}) {
  final linkRe = RegExp(r'\[([^\]]+)\]\(([^)]+)\)');
  final exported = <String, String>{};
  final baseRepo = repositoryUrl.replaceAll(RegExp(r'/+$'), '');

  for (final rel in repo.files) {
    if (!rel.startsWith('wiki/') || !rel.endsWith('.md')) {
      continue;
    }
    final fileName = p.basename(rel);
    final raw = repo.readFile(rel);
    final rewritten = raw.replaceAllMapped(linkRe, (m) {
      final text = m.group(1)!;
      final target = m.group(2)!.trim();
      if (target.startsWith('http://') ||
          target.startsWith('https://') ||
          target.startsWith('mailto:') ||
          target.startsWith('#')) {
        return m.group(0)!;
      }
      final parts = target.split('#');
      final pathPart = parts[0];
      final anchor = parts.length > 1 ? '#${parts.sublist(1).join('#')}' : '';
      if (pathPart.startsWith('../')) {
        final repoTarget = p
            .normalize(p.join('wiki', pathPart))
            .replaceAll(r'\', '/');
        return '[$text]($baseRepo/blob/$branch/$repoTarget$anchor)';
      }
      if (pathPart.endsWith('.md')) {
        final slug = pathPart.substring(0, pathPart.length - 3);
        return '[$text]($slug$anchor)';
      }
      return m.group(0)!;
    });
    exported[fileName] = rewritten;
  }

  return exported;
}
