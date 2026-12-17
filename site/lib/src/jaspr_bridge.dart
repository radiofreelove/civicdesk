import 'package:civicdesk_ui/civicdesk_ui.dart';
import 'package:jaspr/dom.dart' show RawText;
import 'package:jaspr/server.dart';

/// Converts a shared [UiNode] tree into a Jaspr [Component] tree.
Component uiNodeToJaspr(UiNode node) {
  switch (node) {
    case UiText(:final text):
      return Component.text(text);
    case UiRawSvg(:final svg):
      return RawText(svg);
    case UiElement(
      :final tag,
      :final className,
      :final id,
      :final attributes,
      :final children,
    ):
      return Component.element(
        tag: tag,
        classes: className,
        id: id,
        attributes: attributes.isEmpty ? null : attributes,
        children: [for (final child in children) uiNodeToJaspr(child)],
      );
  }
}

/// Wraps a [CivicPages] `<html>` [UiElement] inside a Jaspr [Document].
Document uiHtmlToJasprDocument(
  UiElement htmlRoot, {
  required String stylesheetHref,
  bool inSitemap = true,
  String? canonicalUrl,
}) {
  final headEl = htmlRoot.children[0] as UiElement;
  final bodyEl = htmlRoot.children[1] as UiElement;

  var title = 'CivicDesk';
  var description = '';
  for (final child in headEl.children) {
    if (child is UiElement &&
        child.tag == 'title' &&
        child.children.isNotEmpty) {
      final first = child.children.first;
      if (first is UiText) {
        title = first.text;
      }
    } else if (child is UiElement &&
        child.tag == 'meta' &&
        child.attributes['name'] == 'description') {
      description = child.attributes['content'] ?? '';
    }
  }

  return Document(
    title: title,
    lang: 'en',
    base: null,
    viewport: 'width=device-width, initial-scale=1',
    meta: {
      'description': description,
      'color-scheme': 'light dark',
      'format-detection': 'telephone=no',
      if (!inSitemap) 'robots': 'noindex',
    },
    head: [
      if (inSitemap && canonicalUrl != null)
        Component.element(
          tag: 'link',
          attributes: {'rel': 'canonical', 'href': canonicalUrl},
        ),
      const Component.element(
        tag: 'link',
        attributes: {
          'rel': 'icon',
          'href': '/favicon.svg',
          'type': 'image/svg+xml',
        },
      ),
      Component.element(
        tag: 'link',
        attributes: {'rel': 'stylesheet', 'href': stylesheetHref},
      ),
    ],
    body: Component.fragment([
      for (final child in bodyEl.children) uiNodeToJaspr(child),
    ]),
  );
}
