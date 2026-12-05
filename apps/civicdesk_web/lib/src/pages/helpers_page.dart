import 'package:civicdesk_core/civicdesk_core.dart';
import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../components/civic_layout.dart';
import '../components/icon_svg.dart';
import '../components/web_helpers.dart';

/// Helper / navigator guide page (`/helpers/`).
class HelpersPage extends StatelessComponent {
  const HelpersPage({
    required this.assets,
    this.routePath = '/helpers/',
    this.stateRoutes = StateRoutePaths.singleStateRoot,
    this.safetySlug,
    this.idRecordsSlug,
    this.jurisdiction = JurisdictionRegistry.defaultJurisdiction,
    this.steward = JurisdictionRegistry.steward,
    super.key,
  });

  final AssetPaths assets;
  final String routePath;
  final StateRoutePaths stateRoutes;
  final String? safetySlug;
  final String? idRecordsSlug;
  final JurisdictionConfig jurisdiction;
  final SiteStewardConfig steward;

  @override
  Component build(BuildContext context) {
    final emailUrl = buildEmailMismatchUrl(
      routePath: routePath,
      steward: steward,
    );
    final safetyHref = safetySlug != null
        ? '/$safetySlug/'
        : '/${jurisdiction.slugPrefix}/safety-options/';
    final idHref = idRecordsSlug != null
        ? '/$idRecordsSlug/'
        : '/${jurisdiction.slugPrefix}/id-records/';

    return CivicLayout(
      title: 'Helping Someone Use ${steward.siteName} (${jurisdiction.name})',
      description:
          'Guide and printable 1-page QR flyer for 211 navigators, librarians, legal aid intake staff, and helpers sharing ${steward.siteName} in ${jurisdiction.name}.',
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
          a(href: stateRoutes.topicsHref, classes: 'cd-back-link', [
            const IconSvg('arrow_left', small: true),
            span([Component.text(jurisdiction.allTopicsLabel)]),
          ]),
          nav(
            classes: 'cd-section-label',
            attributes: const {'aria-label': 'State'},
            [
              Component.text('Viewing ${jurisdiction.name} \u00B7 '),
              for (var i = 0; i < JurisdictionRegistry.allStates.length; i++) ...[
                if (i > 0) const Component.text(' \u00B7 '),
                a(
                  href: '/${JurisdictionRegistry.allStates[i].slugPrefix}/helpers/',
                  attributes:
                      JurisdictionRegistry.allStates[i].code == jurisdiction.code
                          ? const {'aria-current': 'page'}
                          : null,
                  [Component.text(JurisdictionRegistry.allStates[i].name)],
                ),
              ],
            ],
          ),
        ]),
        h1([Component.text('Helping someone use ${steward.siteName}')]),
        const p(classes: 'cd-lead', [
          Component.text(
            'A quick guide for 211 navigators, librarians, legal aid intake staff, community health workers, and family members.',
          ),
        ]),
        div(classes: 'cd-tools-row cd-no-print', [
          a(href: stateRoutes.flyerHref, classes: 'cd-btn', const [
            IconSvg('printer', small: true),
            span([Component.text('Open printable 1-page flyer')]),
          ]),
        ]),
        div(classes: 'cd-card-stack', [
          const article(classes: 'cd-card', [
            h2([Component.text('What to tell the person you are helping')]),
            p(classes: 'cd-clock-note', [
              Component.text(
                'CivicDesk is free, independent, and not a government agency or legal advice. Nothing typed or tapped is ever saved. There are no accounts, no cookies, and no tracking. Every pass cites the primary law and the date it was checked.',
              ),
            ]),
          ]),
          article(classes: 'cd-card', [
            const h2([Component.text('How to walk through a pass together')]),
            ul(classes: 'cd-proof-list', [
              const li([
                strong([Component.text('Fix a wrong tap anytime:')]),
                Component.text(' Select '),
                em([Component.text('Change')]),
                Component.text(
                  ' below the pass heading to pick a different option; on single-page privacy topics (',
                ),
                em([Component.text('Name & ID')]),
                Component.text(' and '),
                em([Component.text('Lease & Safety')]),
                Component.text(
                  '), use the buttons directly above the pass so choices stay out of browser history.',
                ),
              ]),
              const li([
                strong([Component.text('Print or copy the cover slip:')]),
                Component.text(' Open '),
                em([Component.text('Printable legal cover slip')]),
                Component.text(
                  ' to print a clerk-facing citation sheet or tap ',
                ),
                em([Component.text('Copy cover slip')]),
                Component.text(
                  ' to paste into an online portal message or email.',
                ),
              ]),
              li([
                const strong([Component.text('Use legal bridges:')]),
                const Component.text(' Open '),
                a(href: stateRoutes.bridgesHref, const [
                  Component.text('Bridges'),
                ]),
                const Component.text(
                  ' to reuse one benefit letter to skip repeat checks or request fee waivers.',
                ),
              ]),
              const li([
                strong([Component.text('Save a local deadline alarm:')]),
                Component.text(' Enter the notice date and tap '),
                em([Component.text('Save .ics')]),
                Component.text(
                  ' to save a local calendar reminder. Nothing is sent to a server.',
                ),
              ]),
              const li([
                strong([Component.text('Verify the exact law:')]),
                Component.text(' Open '),
                em([Component.text('Law, dates & official links')]),
                Component.text(
                  ' to see every statute, regulation, discretion boundary, and proof protection.',
                ),
              ]),
            ]),
          ]),
          article(classes: 'cd-card', [
            h2([Component.text(jurisdiction.facilitatorHeading)]),
            p(classes: 'cd-clock-note', [
              Component.text('${jurisdiction.facilitatorSummary} '),
              for (var i = 0; i < jurisdiction.facilitatorLinks.length; i++) ...[
                if (i > 0) const Component.text(' \u00B7 '),
                a(href: jurisdiction.facilitatorLinks[i].url, [
                  Component.text(jurisdiction.facilitatorLinks[i].label),
                ]),
              ],
            ]),
          ]),
          article(classes: 'cd-card', [
            const h2([Component.text('Shared-computer & history privacy note')]),
            p(classes: 'cd-clock-note', [
              const strong([Component.text('Important for sharing links:')]),
              const Component.text(' On '),
              a(href: safetyHref, const [Component.text('Lease & Safety')]),
              const Component.text(' and '),
              a(href: idHref, const [Component.text('Name & ID')]),
              const Component.text(
                ', choices intentionally stay on one neutral URL so specific selections never enter browser history. When sending either page to a resident, let them know which option to choose once it opens. Both routes also include a sticky ',
              ),
              const em([Component.text('Exit this page')]),
              const Component.text(' button and triple-'),
              const strong([Component.text('Shift')]),
              const Component.text(
                ' quick exit (pressing Shift three times clears the page and opens weather.gov; kept only on those two sensitive pages so general pages stay calm).',
              ),
            ]),
          ]),
          article(classes: 'cd-card', [
            const h2([Component.text('Report a real-world agency mismatch')]),
            p(classes: 'cd-clock-note', [
              const Component.text(
                'If a local office, landlord, or court asks for extra paperwork not required by law, or if a rule changes, email ',
              ),
              strong([Component.text(steward.stewardName)]),
              const Component.text(' at '),
              a(href: emailUrl, [Component.text(steward.stewardEmail)]),
              const Component.text(' (no GitHub account needed) or file on '),
              a(href: '${steward.repoUrl}/issues', const [
                Component.text('GitHub'),
              ]),
              const Component.text(
                '. Never send personal or case details; verified updates are logged publicly with new automated tests.',
              ),
            ]),
          ]),
        ]),
      ],
    );
  }
}
