import 'package:civicdesk_core/civicdesk_core.dart';
import 'package:jaspr/server.dart';

import 'civicdesk_web.dart';

/// Pure static Jaspr server entrypoint (`main.server.dart`, zero `@client` hydration).
///
/// Full site pre-rendering (including `/v1/*.json`, `/llms.txt`, content-hashed
/// CSS/JS, and conformance build gates) is executed by `packages/civicdesk_compiler`,
/// which renders every route directly through [JasprStaticRenderer] and the
/// Jaspr components exported by `civicdesk_web`.
void main() {
  Jaspr.initializeApp(options: const ServerOptions());
  runApp(
    const AboutPage(
      assets: AssetPaths(
        cssHref: '/assets/site.css',
        themeInitJsHref: '/assets/theme-init.js',
        jsHref: '/assets/app.js',
      ),
      jurisdiction: JurisdictionRegistry.defaultJurisdiction,
    ),
  );
}
