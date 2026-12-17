import 'package:meta/meta.dart';

/// Pure-Dart virtual DOM node shared across Jaspr static rendering and the Worker.
sealed class UiNode {
  const UiNode();

  /// Renders this node into safe HTML5 markup.
  String toHtmlString();
}

/// Escaped plain text node.
@immutable
final class UiText extends UiNode {
  const UiText(this.text);

  final String text;

  @override
  String toHtmlString() => _escapeHtmlText(text);
}

/// Trusted constant inline SVG fragment (used strictly for aria-hidden icons).
@immutable
final class UiRawSvg extends UiNode {
  const UiRawSvg(this.svg);

  final String svg;

  @override
  String toHtmlString() => svg;
}

/// HTML element node with explicit attributes and children.
@immutable
final class UiElement extends UiNode {
  const UiElement({
    required this.tag,
    this.className,
    this.id,
    this.attributes = const {},
    this.children = const [],
  });

  static const Set<String> _voidTags = {'meta', 'link', 'input', 'br', 'hr'};

  final String tag;
  final String? className;
  final String? id;
  final Map<String, String> attributes;
  final List<UiNode> children;

  @override
  String toHtmlString() {
    final buf = StringBuffer('<$tag');
    if (id != null && id!.isNotEmpty) {
      buf.write(' id="${_escapeAttr(id!)}"');
    }
    if (className != null && className!.isNotEmpty) {
      buf.write(' class="${_escapeAttr(className!)}"');
    }
    for (final entry in attributes.entries) {
      if (entry.value.isEmpty) {
        buf.write(' ${entry.key}');
      } else {
        buf.write(' ${entry.key}="${_escapeAttr(entry.value)}"');
      }
    }
    buf.write('>');
    if (_voidTags.contains(tag)) {
      return buf.toString();
    }
    for (final child in children) {
      buf.write(child.toHtmlString());
    }
    buf.write('</$tag>');
    return buf.toString();
  }
}

/// Serializes a complete `<!DOCTYPE html>` document from a [UiElement].
String renderHtmlDocument(UiElement rootHtml) {
  return '<!DOCTYPE html>\n${rootHtml.toHtmlString()}\n';
}

String _escapeHtmlText(String s) {
  return s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;');
}

String _escapeAttr(String s) {
  return s
      .replaceAll('&', '&amp;')
      .replaceAll('"', '&quot;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;');
}
