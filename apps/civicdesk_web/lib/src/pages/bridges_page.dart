import 'package:civicdesk_core/civicdesk_core.dart';
import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../components/authority_pill.dart';
import '../components/civic_layout.dart';
import '../components/icon_svg.dart';
import '../components/web_helpers.dart';

/// Pre-rendered static Rung 5 & 6 Legal Bridges page (`/bridges/` and
/// `/bridges/<proof>/`), 100% functional without JavaScript.
class BridgesPage extends StatelessComponent {
  const BridgesPage({
    required this.allBridges,
    required this.displayedBridges,
    required this.activeProof,
    required this.availableProofs,
    required this.routePath,
    required this.assets,
    this.stateRoutes = StateRoutePaths.singleStateRoot,
    this.jurisdiction = JurisdictionRegistry.defaultJurisdiction,
    super.key,
  });

  final List<LegalBridge> allBridges;
  final List<LegalBridge> displayedBridges;
  final ProofToken? activeProof;
  final List<ProofToken> availableProofs;
  final String routePath;
  final AssetPaths assets;
  final StateRoutePaths stateRoutes;
  final JurisdictionConfig jurisdiction;

  @override
  Component build(BuildContext context) {
    final activeProofLabel = activeProof?.labelForJurisdiction(
      jurisdiction.code,
    );
    final statusText = activeProof == null
        ? 'Showing all ${displayedBridges.length} legal bridges.'
        : '$activeProofLabel unlocks ${displayedBridges.length} of ${allBridges.length} legal bridges.';

    final activeTitle = activeProof == null
        ? 'Reuse One Benefit Letter: ${jurisdiction.name} Proof Skips'
        : '$activeProofLabel: ${jurisdiction.name} Proof Skips';

    final medicaidLabel = ProofToken.medicaid.labelForJurisdiction(
      jurisdiction.code,
    );
    final poLabel = ProofToken.protectiveOrder.labelForJurisdiction(
      jurisdiction.code,
    );
    final description = activeProof == null
        ? 'Already have an active $medicaidLabel, SNAP, TANF, SSI, WIC, LIHEAP, MSP, or $poLabel record? See which repeat checks, fees, and delays it can skip in ${jurisdiction.name}. Free. Nothing saved.'
        : 'See which ${displayedBridges.length} ${jurisdiction.name} programs, court waivers, and protections accept your $activeProofLabel. Printable slips included. Free. Nothing saved.';

    return CivicLayout(
      title: activeTitle,
      description: description,
      safetySensitive: false,
      surface: 'reference',
      routePath: routePath,
      canonicalPath: routePath,
      assets: assets,
      jurisdiction: jurisdiction,
      stateRoutes: stateRoutes,
      children: [
        nav(
          classes: 'cd-step-meta cd-no-print',
          attributes: const {'aria-label': 'State'},
          [
            span(classes: 'cd-section-label', [
              Component.text('Viewing ${jurisdiction.name} \u00B7 '),
            ]),
            for (var i = 0; i < JurisdictionRegistry.allStates.length; i++) ...[
              if (i > 0) const Component.text(' \u00B7 '),
              a(
                href: '/${JurisdictionRegistry.allStates[i].slugPrefix}/bridges/',
                attributes:
                    JurisdictionRegistry.allStates[i].code == jurisdiction.code
                        ? const {'aria-current': 'page'}
                        : null,
                [Component.text(JurisdictionRegistry.allStates[i].name)],
              ),
            ],
          ],
        ),
        const h1([Component.text('Reuse one benefit letter.')]),
        const p(classes: 'cd-lead', [
          Component.text(
            'A bridge lets one document prove the same fact in another program, so you do not prove it twice. Pick a letter or order to see what it unlocks.',
          ),
        ]),
        nav(
          classes: 'cd-filter-nav cd-no-print',
          attributes: {'aria-label': 'Filter by benefit letter'},
          [
            const p(classes: 'cd-seg-prompt', [
              Component.text('Letters you already hold'),
            ]),
            div(classes: 'cd-seg-track cd-seg-track-wrap', [
              a(
                href: stateRoutes.bridgesHref,
                classes: 'cd-seg-btn',
                attributes: activeProof == null
                    ? const {'aria-current': 'page'}
                    : null,
                [Component.text('All (${allBridges.length})')],
              ),
              for (final tok in availableProofs)
                a(
                  href: '${stateRoutes.bridgesHref}${tok.wireValue}/',
                  classes: 'cd-seg-btn',
                  attributes: activeProof == tok
                      ? const {'aria-current': 'page'}
                      : null,
                  [Component.text(tok.labelForJurisdiction(jurisdiction.code))],
                ),
            ]),
          ],
        ),
        div(classes: 'cd-status-row', [
          p(id: 'cd-bridge-status', classes: 'cd-section-label', [
            Component.text(statusText),
          ]),
          if (activeProof != null)
            a(
              href: stateRoutes.bridgesHref,
              classes: 'cd-btn cd-btn-secondary cd-btn-compact cd-no-print',
              const [Component.text('Clear selection')],
            ),
        ]),
        div(classes: 'cd-card-stack', [
          for (final b in displayedBridges) _buildBridgeCard(b),
        ]),
      ],
    );
  }

  Component _buildBridgeCard(LegalBridge b) {
    final skipType = b.rung == 6 ? 'Automatic agency match' : 'Counts as proof';
    final srcLabel = '${b.cite} (${sourceHostLabel(b.sourceUrl)})';
    return article(
        id: b.bridgeId,
        classes: 'cd-card',
        attributes: const {'data-cd-print-card': 'true'},
        [
      div(classes: 'cd-pass-head', [
        h2([Component.text(b.toLabel)]),
        PassHeaderAuthority(modes: [b.decisionMode], primary: b.decisionMode),
      ]),
      p(classes: 'cd-clock-note', [
        strong([Component.text('$skipType:')]),
        Component.text(' ${b.fromLabel} \u2192 ${b.frictionBypassed}'),
      ]),
      p(classes: 'cd-clock-note', [
        const strong([Component.text('Also requires:')]),
        Component.text(' ${b.alsoRequires}'),
      ]),
      if (b.oververificationWarning case final warn?)
        div(classes: 'cd-shield-box', [
          const strong([Component.text('Proof check:')]),
          Component.text(' $warn'),
        ]),
      div(classes: 'cd-meta-row', [
        a(href: b.officialUrl, classes: 'cd-official-link', [
          const IconSvg('external', small: true),
          span([Component.text(b.officialLabel)]),
        ]),
      ]),
      details(
        classes: 'cd-details',
        attributes: {
          'data-cd-cover-details': 'true',
          'data-cd-print-open': 'true',
        },
        [
          const DetailsSummary(
            iconName: 'document',
            label: 'Printable legal cover slip & source',
          ),
          div(classes: 'cd-details-body', [
            div(
              classes: 'cd-cover-slip',
              attributes: {'data-cd-slip-cites': b.cite},
              [
                const p(classes: 'cd-slip-heading', [
                  strong([
                    span(classes: 'cd-slip-en-only', [
                      Component.text(
                        'Cover slip (printed law-citation sheet to attach to your form or notice):',
                      ),
                    ]),
                    span(classes: 'cd-slip-bilingual-only', [
                      span(attributes: {'lang': 'es'}, [
                        Component.text(
                          'Hoja de presentaci\u00F3n legal biling\u00FCe',
                        ),
                      ]),
                      Component.text(' / Bilingual legal cover slip:'),
                    ]),
                  ]),
                ]),
                p([
                  span(
                    classes: 'cd-slip-es',
                    attributes: const {'lang': 'es'},
                    [
                      Component.text(
                        'Espa\u00F1ol (resumen): Presento este aviso o solicitud por escrito conforme a ${b.cite}. Solicito confirmaci\u00F3n por escrito de recibo y de los pr\u00F3ximos pasos.',
                      ),
                    ],
                  ),
                  const span(classes: 'cd-slip-bilingual-only', [
                    Component.text('English: '),
                  ]),
                  span(classes: 'cd-slip-en', [
                    Component.text(b.coverSlipText),
                  ]),
                ]),
                const p(classes: 'cd-slip-blanks', [
                  span(classes: 'cd-slip-en-only', [
                    Component.text(
                      'Name: ________________________ \u00A0 Date: ______________ \u00A0 Case / ID #: __________________',
                    ),
                  ]),
                  span(classes: 'cd-slip-bilingual-only', [
                    span(attributes: {'lang': 'es'}, [
                      Component.text('Nombre'),
                    ]),
                    Component.text(' / Name: __________________ \u00A0 '),
                    span(attributes: {'lang': 'es'}, [
                      Component.text('Fecha'),
                    ]),
                    Component.text(' / Date: ____________ \u00A0 '),
                    span(attributes: {'lang': 'es'}, [
                      Component.text('N.\u00BA de caso o ID'),
                    ]),
                    Component.text(' / Case or ID #: ______________'),
                  ]),
                ]),
                p([
                  const strong([Component.text('Law:')]),
                  const Component.text(' '),
                  a(href: b.sourceUrl, [Component.text(srcLabel)]),
                  Component.text(' (checked ${formatHumanDate(b.lastVerified)})'),
                ]),
              ],
            ),
            if (b.discretion case final d?)
              p([
                const strong([Component.text('Decision maker:')]),
                Component.text(' ${d.authorityHolder}: ${d.bounds}'),
              ]),
            if (b.statusNote case final note?)
              p([
                const strong([Component.text('Note:')]),
                Component.text(' $note'),
              ]),
            const div(classes: 'cd-tools-row cd-no-print', [
              button(
                type: ButtonType.button,
                classes: 'cd-btn cd-btn-secondary cd-js-only',
                attributes: {
                  'data-cd-print': 'true',
                  'data-cd-print-scope': 'card',
                },
                [
                  IconSvg('printer', small: true),
                  span([Component.text('Print slip')]),
                ],
              ),
              button(
                type: ButtonType.button,
                classes: 'cd-btn cd-btn-secondary cd-js-only',
                attributes: {'data-cd-copy-slip': 'true'},
                [
                  IconSvg('copy', small: true),
                  span([Component.text('Copy cover slip')]),
                ],
              ),
              button(
                type: ButtonType.button,
                classes: 'cd-btn cd-btn-secondary cd-js-only',
                attributes: {
                  'data-cd-slip-bilingual': 'true',
                  'aria-pressed': 'false',
                },
                [
                  IconSvg('globe', small: true),
                  span([
                    span(attributes: {'lang': 'es'}, [
                      Component.text('Espa\u00F1ol'),
                    ]),
                    Component.text(' / Bilingual'),
                  ]),
                ],
              ),
              span(
                classes: 'cd-copy-status',
                attributes: {
                  'data-cd-copy-status': 'true',
                  'aria-live': 'polite',
                },
                [],
              ),
            ]),
          ]),
        ],
      ),
    ]);
  }
}
