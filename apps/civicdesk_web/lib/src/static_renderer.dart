import 'dart:convert';

import 'package:jaspr/server.dart';

/// Pure static Jaspr HTML renderer (`main.server.dart` / zero `@client` hydration).
abstract final class JasprStaticRenderer {
  static void ensureInitialized() {
    if (!Jaspr.isInitialized) {
      Jaspr.initializeApp(options: const ServerOptions());
    }
  }

  /// Renders a root [Document] [component] into compact, strict-CSP static HTML.
  static Future<String> renderDocument(Component component) async {
    ensureInitialized();
    final response = await renderComponent(component, standalone: false);
    final rawHtml = utf8.decode(response.body);
    return compactHtml(rawHtml);
  }

  static final RegExp _htmlVoidSelfCloseRe = RegExp(
    r'<(meta|link|input|br|hr|img|source)\b([^>]*?)\s*/>',
    caseSensitive: false,
  );

  /// Compacts formatting whitespace between tags and emits HTML5 void-element
  /// syntax without trailing slashes (leaving inline SVG self-closing tags intact).
  static String compactHtml(String html) {
    final lines = html
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .join('\n');
    return lines
        .replaceAll('>\n<', '><')
        .replaceAllMapped(_htmlVoidSelfCloseRe, (m) => '<${m[1]}${m[2]}>');
  }
}
