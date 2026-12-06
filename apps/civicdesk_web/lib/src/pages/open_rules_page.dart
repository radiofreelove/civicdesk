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
    this.forms = const [],
    this.driftEntries = const [],
    this.jurisdiction = JurisdictionRegistry.defaultJurisdiction,
    this.states = const [],
    this.stateRoutes = StateRoutePaths.singleStateRoot,
    this.steward = JurisdictionRegistry.steward,
    super.key,
  });

  final List<FactEntry> facts;
  final List<ConceptMap> concepts;
  final int workflowCount;
  final int caseCount;
  final AssetPaths assets;
  final List<FormDefinition> forms;
  final List<DriftEntry> driftEntries;
  final JurisdictionConfig jurisdiction;
  final List<JurisdictionConfig> states;
  final StateRoutePaths stateRoutes;
  final SiteStewardConfig steward;

  @override
  Component build(BuildContext context) {
    final effectiveStates = states.isNotEmpty
        ? states
        : (JurisdictionRegistry.allStates.length > 1
              ? JurisdictionRegistry.allStates
              : [jurisdiction]);
    final scopeLabel = CivicLayout.formatJurisdictionList(effectiveStates);
    final description =
        'Open machine-readable $scopeLabel civic rules, JSON Schemas, cross-program reconciliation maps, zero-PII fact catalog, verified counter drift log, and automated conformance tests.';
    final baseOrigin = steward.siteOrigin.replaceFirst(RegExp(r'/+$'), '');

    return CivicLayout(
      title: 'Open rules, tests & reconciliation',
      description: description,
      safetySensitive: false,
      surface: 'reference',
      routePath: '/open/',
      canonicalPath: '/open/',
      assets: assets,
      jurisdiction: jurisdiction,
      states: effectiveStates,
      stateRoutes: stateRoutes,
      steward: steward,
      jsonLd: {
        '@context': 'https://schema.org',
        '@type': 'Dataset',
        'name': 'CivicDesk Open Civic Rules & Conformance Registry',
        'url': '$baseOrigin/open/',
        'description': description,
        'spatialCoverage': [
          for (final state in effectiveStates)
            {'@type': 'AdministrativeArea', 'name': state.name},
        ],
        'isAccessibleForFree': true,
        'license': 'https://creativecommons.org/licenses/by/4.0/',
        'distribution': {
          '@type': 'DataDownload',
          'contentUrl': '$baseOrigin/v1/index.json',
          'encodingFormat': 'application/json',
        },
      },
      children: [
        const h1([Component.text('Open rules, tests & reconciliation')]),
        p(classes: 'cd-lead', [
          Component.text(
            '$workflowCount compiled workflows verified by $caseCount automated conformance scenarios (${forms.length} forms, ${driftEntries.length} logged counter/litigation checks). Free for agencies, legal aid, and AI assistants.',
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
              if (driftEntries.isNotEmpty)
                const li([
                  a(href: '#drift', [Component.text('Verified drift log')]),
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
                Component.text('JSON API'),
              ]),
              span(classes: 'cd-tile-cue', [
                Component.text(
                  '/v1/index.json, /v1/forms.json & /v1/drift.json',
                ),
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
          a(href: '/v1/attestations/index.json', classes: 'cd-tile', [
            span(classes: 'cd-tile-icon', [IconSvg('shield')]),
            span(classes: 'cd-tile-body', [
              span(classes: 'cd-tile-title', [
                Component.text('Open attestation spec'),
              ]),
              span(classes: 'cd-tile-cue', [
                Component.text(
                  '/v1/attestations/ SD-JWT VC & W3C VC 2.0',
                ),
              ]),
            ]),
            span(classes: 'cd-tile-arrow', [
              IconSvg('arrow_right', small: true),
            ]),
          ]),
        ]),
        if (driftEntries.isNotEmpty)
          section(
            id: 'drift',
            classes: 'cd-card cd-toc-target',
            attributes: {'aria-label': 'Verified agency and counter drift log'},
            [
              const h2([Component.text('Verified agency & counter drift log')]),
              const p(classes: 'cd-clock-note', [
                Component.text(
                  'Public zero-PII record linking live clerk/agency demands and federal litigation stays directly to conformance tests.',
                ),
              ]),
              ul(classes: 'cd-compare-list', [
                for (final d in driftEntries)
                  li(classes: 'cd-compare-item', [
                    h3([
                      Component.text('${d.actorType.label}: ${d.actorLabel}'),
                    ]),
                    p(classes: 'cd-clock-note', [
                      const strong([Component.text('Observed: ')]),
                      Component.text(d.observedPractice),
                    ]),
                    p(classes: 'cd-clock-note', [
                      const strong([Component.text('Law requires: ')]),
                      Component.text(d.legalRequirement),
                    ]),
                    p(classes: 'cd-clock-note', [
                      const strong([Component.text('Status: ')]),
                      Component.text('${d.resolutionStatus.label} (${d.observedDate}) - '),
                      Component.text('${d.resolutionSummary} '),
                      code([Component.text(d.conformanceTestCase)]),
                      const Component.text(' \u00B7 '),
                      a(href: d.sourceUrl, [
                        Component.text(
                          '${d.cite} (${sourceHostLabel(d.sourceUrl)})',
                        ),
                      ]),
                    ]),
                  ]),
              ]),
            ],
          ),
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
