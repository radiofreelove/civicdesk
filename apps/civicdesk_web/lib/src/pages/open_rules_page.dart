import 'package:civicdesk_core/civicdesk_core.dart';
import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../components/civic_layout.dart';
import '../components/icon_svg.dart';
import '../components/web_helpers.dart';

/// Open Rules, Reconciliation & Conformance API reference page (`/open/`).
class OpenRulesPage extends StatelessComponent {
  const OpenRulesPage({
    required this.facts,
    required this.concepts,
    required this.workflowCount,
    required this.caseCount,
    required this.assets,
    this.jurisdiction = JurisdictionRegistry.defaultJurisdiction,
    super.key,
  });

  final List<FactEntry> facts;
  final List<ConceptMap> concepts;
  final int workflowCount;
  final int caseCount;
  final AssetPaths assets;
  final JurisdictionConfig jurisdiction;

  @override
  Component build(BuildContext context) {
    return CivicLayout(
      title: 'Open Rules, Reconciliation & Conformance API',
      description:
          'Open machine-readable ${jurisdiction.name} civic rules, JSON Schemas, cross-program reconciliation maps, zero-PII fact catalog, and automated conformance tests.',
      safetySensitive: false,
      surface: 'reference',
      routePath: '/open/',
      assets: assets,
      jurisdiction: jurisdiction,
      children: [
        const h1([Component.text('Open rules, tests & reconciliation')]),
        p(classes: 'cd-lead', [
          Component.text(
            '$workflowCount compiled workflows verified by $caseCount automated conformance scenarios. Free for agencies, legal aid, and AI assistants.',
          ),
        ]),
        nav(
          classes: 'cd-toc cd-no-print',
          attributes: {'aria-label': 'On this page'},
          [
            const p(classes: 'cd-toc-title', [Component.text('On this page')]),
            ul(classes: 'cd-toc-list', [
              const li([
                a(href: '#api', [Component.text('JSON API & schemas')]),
              ]),
              for (final c in concepts)
                li([
                  a(href: '#concept-${c.conceptId}', [
                    Component.text('${c.label} map'),
                  ]),
                ]),
              const li([
                a(href: '#facts', [Component.text('Fact catalog')]),
              ]),
              const li([
                a(href: '#guarantees', [
                  Component.text('Technical guarantees'),
                ]),
              ]),
            ]),
          ],
        ),
        const div(id: 'api', classes: 'cd-tile-grid cd-toc-target', [
          a(href: '/v1/index.json', classes: 'cd-tile', [
            span(classes: 'cd-tile-icon', [IconSvg('document')]),
            span(classes: 'cd-tile-body', [
              span(classes: 'cd-tile-title', [
                Component.text('JSON API index'),
              ]),
              span(classes: 'cd-tile-cue', [
                Component.text('/v1/index.json, /v1/inputs.json & schemas'),
              ]),
            ]),
            span(classes: 'cd-tile-arrow', [
              IconSvg('arrow_right', small: true),
            ]),
          ]),
          a(href: '/llms.txt', classes: 'cd-tile', [
            span(classes: 'cd-tile-icon', [IconSvg('spark')]),
            span(classes: 'cd-tile-body', [
              span(classes: 'cd-tile-title', [
                Component.text('AI rules guide'),
              ]),
              span(classes: 'cd-tile-cue', [
                Component.text('/llms.txt machine instructions'),
              ]),
            ]),
            span(classes: 'cd-tile-arrow', [
              IconSvg('arrow_right', small: true),
            ]),
          ]),
        ]),
        section(
          classes: 'cd-card-stack',
          attributes: {'aria-label': 'Cross-program reconciliation maps'},
          [
            for (final c in concepts)
              article(id: 'concept-${c.conceptId}', classes: 'cd-card', [
                h2([Component.text('${c.label} across programs')]),
                p(classes: 'cd-clock-note', [Component.text(c.summary)]),
                ul(classes: 'cd-compare-list', [
                  for (final prog in c.programs)
                    li(classes: 'cd-compare-item', [
                      h3([Component.text(prog.programName)]),
                      p(classes: 'cd-clock-note', [
                        Component.text(prog.definition),
                      ]),
                      p(classes: 'cd-clock-note', [
                        const strong([Component.text('Window:')]),
                        Component.text(' ${prog.window} \u00B7 '),
                        a(href: prog.sourceUrl, [
                          Component.text(
                            '${prog.cite} (${sourceHostLabel(prog.sourceUrl)})',
                          ),
                        ]),
                      ]),
                    ]),
                ]),
              ]),
          ],
        ),
        section(
          id: 'facts',
          classes: 'cd-card cd-toc-target',
          attributes: {'aria-label': 'Zero-PII authoritative fact catalog'},
          [
            const h2([Component.text('Authoritative fact catalog (zero PII)')]),
            ul(classes: 'cd-compare-list', [
              for (final f in facts)
                li(classes: 'cd-compare-item', [
                  h3([Component.text(f.label)]),
                  p(classes: 'cd-clock-note', [
                    Component.text(f.plainDescription),
                  ]),
                  p(classes: 'cd-clock-note', [
                    const strong([Component.text('Source:')]),
                    const Component.text(' '),
                    a(href: f.authoritativeSource.url, [
                      Component.text(
                        '${f.authoritativeSource.agency} (${f.authoritativeSource.system})',
                      ),
                    ]),
                    const Component.text(' \u00B7 '),
                    const strong([Component.text('Type:')]),
                    Component.text(' ${f.volatility.displayLabel}'),
                  ]),
                ]),
            ]),
          ],
        ),
        const section(
          id: 'guarantees',
          classes: 'cd-card cd-toc-target',
          attributes: {
            'aria-label': 'Technical security and caching guarantees',
          },
          [
            h2([Component.text('Technical security & caching guarantees')]),
            p(classes: 'cd-clock-note', [
              Component.text(
                'Compiled 100% as static files on Cloudflare Workers Static Assets with content-hashed CSS/JS, atomic deploys, strict ',
              ),
              code([
                Component.text("Content-Security-Policy: default-src 'self'"),
              ]),
              Component.text(', '),
              code([Component.text('Referrer-Policy: no-referrer')]),
              Component.text(', and '),
              code([Component.text('Cache-Control: no-store')]),
              Component.text(' on safety-sensitive routes.'),
            ]),
          ],
        ),
      ],
    );
  }
}
