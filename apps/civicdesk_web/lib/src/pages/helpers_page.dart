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
    this.jurisdiction = JurisdictionRegistry.defaultJurisdiction,
    this.steward = JurisdictionRegistry.steward,
    super.key,
  });

  final AssetPaths assets;
  final JurisdictionConfig jurisdiction;
  final SiteStewardConfig steward;

  @override
  Component build(BuildContext context) {
    final emailUrl = buildEmailMismatchUrl(
      routePath: '/helpers/',
      steward: steward,
    );

    return CivicLayout(
      title: 'Helping Someone Use ${steward.siteName}',
      description:
          'Guide and printable 1-page QR flyer for 211 navigators, librarians, legal aid intake staff, and helpers sharing ${steward.siteName} in ${jurisdiction.name}.',
      safetySensitive: false,
      surface: 'reference',
      routePath: '/helpers/',
      assets: assets,
      jurisdiction: jurisdiction,
      steward: steward,
      children: [
        div(classes: 'cd-step-meta cd-no-print', [
          a(href: '/', classes: 'cd-back-link', [
            const IconSvg('arrow_left', small: true),
            span([Component.text(jurisdiction.allTopicsLabel)]),
          ]),
        ]),
        h1([Component.text('Helping someone use ${steward.siteName}')]),
        const p(classes: 'cd-lead', [
          Component.text(
            'A quick guide for 211 navigators, librarians, legal aid intake staff, community health workers, and family members.',
          ),
        ]),
        const div(classes: 'cd-tools-row cd-no-print', [
          a(href: '/helpers/flyer/', classes: 'cd-btn', [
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
          const article(classes: 'cd-card', [
            h2([Component.text('How to walk through a pass together')]),
            ul(classes: 'cd-proof-list', [
              li([
                strong([Component.text('Fix a wrong tap anytime:')]),
                Component.text(' Select '),
                em([Component.text('Change')]),
                Component.text(
                  ' below the pass heading to pick a different option.',
                ),
              ]),
              li([
                strong([Component.text('Print or copy the cover slip:')]),
                Component.text(' Open '),
                em([Component.text('Printable legal cover slip')]),
                Component.text(
                  ' to print a clerk-facing citation sheet or tap ',
                ),
                em([Component.text('Copy text')]),
                Component.text(
                  ' to paste into an online portal message or email.',
                ),
              ]),
              li([
                strong([Component.text('Save a local deadline alarm:')]),
                Component.text(' Enter the notice date and tap '),
                em([Component.text('Save .ics')]),
                Component.text(
                  ' to download a reminder file directly to the device. Nothing is sent to a server.',
                ),
              ]),
              li([
                strong([Component.text('Verify the exact law:')]),
                Component.text(' Open '),
                em([Component.text('Law, dates & official links')]),
                Component.text(
                  ' to see every statute, regulation, discretion boundary, and proof protection.',
                ),
              ]),
            ]),
          ]),
          const article(classes: 'cd-card', [
            h2([Component.text('Shared-computer & history privacy note')]),
            p(classes: 'cd-clock-note', [
              strong([Component.text('Important for sharing links:')]),
              Component.text(' On '),
              a(href: '/or/lease-options/', [Component.text('Lease Options')]),
              Component.text(' and '),
              a(href: '/or/id-records/', [Component.text('Name & ID Records')]),
              Component.text(
                ', choices intentionally stay on one neutral URL so specific selections never enter browser history. When sending either page to a resident, let them know which option to choose once it opens. Both routes also include a sticky ',
              ),
              em([Component.text('Exit this page')]),
              Component.text(' button and triple-'),
              strong([Component.text('Shift')]),
              Component.text(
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
