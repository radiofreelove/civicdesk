import 'dart:io';

import 'package:civicdesk_repo_check/repo_check.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void main() {
  test('exportWikiPages rewrites repo-relative links to GitHub blob URLs', () {
    final tmp = Directory.systemTemp.createTempSync('civicdesk_repo_test_');
    addTearDown(() => tmp.deleteSync(recursive: true));

    Directory(p.join(tmp.path, 'docs')).createSync();
    File(p.join(tmp.path, 'docs', 'README.md')).writeAsStringSync('# Docs\n');
    Directory(p.join(tmp.path, 'wiki')).createSync();
    File(
      p.join(tmp.path, 'wiki', 'Home.md'),
    ).writeAsStringSync('See [FAQ](FAQ.md) and [Docs](../docs/README.md).\n');
    File(p.join(tmp.path, 'wiki', 'FAQ.md')).writeAsStringSync('# FAQ\n');
    File(p.join(tmp.path, 'wiki', '_Sidebar.md'))
        .writeAsStringSync('- [Home](Home.md)\n');
    File(p.join(tmp.path, 'wiki', '_Footer.md'))
        .writeAsStringSync('CivicDesk\n');

    final repo = Repo.scan(tmp.path);
    final exported = exportWikiPages(
      repo,
      repositoryUrl: 'https://github.com/radiofreelove/civicdesk',
    );
    expect(exported['Home.md'], contains('[FAQ](FAQ)'));
    expect(
      exported['Home.md'],
      contains(
        '[Docs](https://github.com/radiofreelove/civicdesk/blob/main/docs/README.md)',
      ),
    );
  });
}
