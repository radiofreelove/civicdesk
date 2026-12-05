import 'package:civicdesk_core/civicdesk_core.dart';
import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../components/civic_layout.dart';
import '../components/icon_svg.dart';
import '../components/web_helpers.dart';

/// Printable one-page QR flyer for libraries, clinics, and 211 desks (`/helpers/flyer/`).
class FlyerPage extends StatelessComponent {
  const FlyerPage({
    required this.workflows,
    required this.assets,
    this.routePath = '/helpers/flyer/',
    this.stateRoutes = StateRoutePaths.singleStateRoot,
    this.jurisdiction = JurisdictionRegistry.defaultJurisdiction,
    this.steward = JurisdictionRegistry.steward,
    super.key,
  });

  final List<RuleWorkflow> workflows;
  final AssetPaths assets;
  final String routePath;
  final StateRoutePaths stateRoutes;
  final JurisdictionConfig jurisdiction;
  final SiteStewardConfig steward;

  @override
  Component build(BuildContext context) {
    final concrete = workflows.where((w) => !w.isAbstract).toList()
      ..sort(
        (left, right) =>
            (left.homeOrder ?? 99).compareTo(right.homeOrder ?? 99),
      );

    final baseOrigin = steward.siteOrigin.replaceFirst(RegExp(r'/+$'), '');
    final qrTarget = stateRoutes.topicsHref == '/'
        ? steward.siteOrigin
        : '$baseOrigin${stateRoutes.topicsHref}';
    final qrDisplayHost = stateRoutes.topicsHref == '/'
        ? steward.siteHost
        : '${steward.siteHost}${stateRoutes.topicsHref}';
    final qrSvg = QrEncoder.renderSvg(
      qrTarget,
      'QR code linking to $qrTarget',
    );
    final medicaidLabel = ProofToken.medicaid.labelForJurisdiction(
      jurisdiction.code,
    );
    final poLabel = ProofToken.protectiveOrder.labelForJurisdiction(
      jurisdiction.code,
    );

    return CivicLayout(
      title: 'Printable One-Page Flyer (${jurisdiction.name})',
      description:
          'Print a one-page ${jurisdiction.name} ${steward.siteName} flyer with a scannable QR code for clinics, libraries, community centers, and court self-help desks.',
      safetySensitive: false,
      surface: 'reference',
      routePath: routePath,
      canonicalPath: routePath,
      assets: assets,
      jurisdiction: jurisdiction,
      stateRoutes: stateRoutes,
      steward: steward,
      children: [
        div(classes: 'cd-step-meta cd-no-print', [
          a(href: stateRoutes.helpersHref, classes: 'cd-back-link', const [
            IconSvg('arrow_left', small: true),
            span([Component.text('Helper guide')]),
          ]),
          const button(
            type: ButtonType.button,
            classes: 'cd-btn cd-js-only',
            attributes: {'data-cd-print': 'true'},
            [
              IconSvg('printer', small: true),
              span([Component.text('Print this flyer')]),
            ],
          ),
        ]),
        article(
          classes: 'cd-flyer',
          attributes: {
            'aria-label': 'Printable ${steward.siteName} one-page flyer',
          },
          [
            div(classes: 'cd-flyer-head', [
              div(classes: 'cd-flyer-title-wrap', [
                h1([
                  Component.text(
                    '${steward.siteName}: Clear next steps for ${jurisdiction.name} rules',
                  ),
                ]),
                const p(classes: 'cd-clock-note', [
                  Component.text(
                    'Action passes with deadlines, required proof, and printable cover slips. Free. No account. Nothing entered is saved.',
                  ),
                ]),
                p(classes: 'cd-flyer-url', [Component.text(qrDisplayHost)]),
              ]),
              div(classes: 'cd-qr-box', [
                RawText(qrSvg),
                p(classes: 'cd-qr-caption', [
                  Component.text('Scan for $qrDisplayHost'),
                ]),
              ]),
            ]),
            ul(classes: 'cd-flyer-grid', [
              for (final w in concrete)
                li(classes: 'cd-flyer-item', [
                  h2([Component.text(w.shortTitle)]),
                  p([Component.text(w.summaryLine)]),
                ]),
              li(classes: 'cd-flyer-item cd-flyer-item-wide', [
                const h2([
                  Component.text('Legal bridges (reuse one benefit letter)'),
                ]),
                p([
                  Component.text(
                    'Use an active $medicaidLabel, SNAP, TANF, SSI, WIC, LIHEAP, MSP, or $poLabel record to skip repeat checks or ask to waive court fees.',
                  ),
                ]),
              ]),
            ]),
            div(classes: 'cd-pass-footer', [
              p(classes: 'cd-pass-help', [
                const strong([Component.text('Need to talk to a person?')]),
                const Component.text(' Call '),
                strong([Component.text(jurisdiction.helplineShortPhone)]),
                const Component.text(' or '),
                strong([
                  Component.text(
                    nonBreakingHyphens(jurisdiction.helplineTollFreeDisplay),
                  ),
                ]),
                const Component.text(' (TTY 711), or text your ZIP code to '),
                strong([Component.text(jurisdiction.helplineSmsCode)]),
                Component.text(
                  ': free, confidential, language interpreters available. Free ${jurisdiction.name} legal aid directory: ',
                ),
                strong([Component.text(jurisdiction.legalAidDisplayHost)]),
                const Component.text('.'),
              ]),
              p(classes: 'cd-pass-disclaimer', [
                Component.text(
                  '${steward.siteName} is an independent public-interest project maintained by ${steward.stewardName} (${steward.stewardEmail}). It is not a government agency and does not provide legal advice.',
                ),
              ]),
            ]),
          ],
        ),
      ],
    );
  }
}
