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
  static final RegExp _htmlWhitespaceRunRe = RegExp(r'[ \t\r\n]+');
  static const String _blockAndDocTagPattern =
      r'(?:!DOCTYPE|html|head|meta|link|title|base|style|script|body|header|nav|main|section|article|aside|footer|h[1-6]|p|ul|ol|li|dl|dt|dd|div|details|summary|form|fieldset|legend|table|thead|tbody|tr|th|td|noscript|hr|svg|path|circle|rect|line|polyline|polygon|g)';
  static final RegExp _htmlAfterBlockOrDocTagRe = RegExp(
    '(<\\/?$_blockAndDocTagPattern\\b[^>]*>) (?=<)',
    caseSensitive: false,
  );
  static final RegExp _htmlBeforeCloseBlockRe = RegExp(
    ' (</$_blockAndDocTagPattern>)',
    caseSensitive: false,
  );
  static final RegExp _htmlAfterOpenBlockRe = RegExp(
    '(<$_blockAndDocTagPattern\\b[^>]*>) ',
    caseSensitive: false,
  );

  /// Compacts formatting whitespace around block/document/SVG tags without
  /// stripping intentional inline spaces, and emits HTML5 void-element syntax.
  static String compactHtml(String html) {
    final collapsed = html
        .replaceAll(_htmlWhitespaceRunRe, ' ')
        .trim()
        .replaceAllMapped(_htmlAfterBlockOrDocTagRe, (m) => m[1]!)
        .replaceAllMapped(_htmlBeforeCloseBlockRe, (m) => m[1]!)
        .replaceAllMapped(_htmlAfterOpenBlockRe, (m) => m[1]!);
    return collapsed.replaceAllMapped(
      _htmlVoidSelfCloseRe,
      (m) => '<${m[1]}${m[2]}>',
    );
  }
}
