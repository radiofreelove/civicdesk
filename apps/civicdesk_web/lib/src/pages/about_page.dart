import 'package:civicdesk_core/civicdesk_core.dart';
import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../components/civic_layout.dart';
import '../components/web_helpers.dart';

/// About CivicDesk page (`/about/`).
class AboutPage extends StatelessComponent {
  const AboutPage({
    required this.assets,
    this.jurisdiction = JurisdictionRegistry.defaultJurisdiction,
    this.states = const [],
    this.stateRoutes = StateRoutePaths.singleStateRoot,
    this.steward = JurisdictionRegistry.steward,
    super.key,
  });

  final AssetPaths assets;
  final JurisdictionConfig jurisdiction;
  final List<JurisdictionConfig> states;
  final StateRoutePaths stateRoutes;
  final SiteStewardConfig steward;

  @override
  Component build(BuildContext context) {
    final emailUrl = buildEmailMismatchUrl(
      routePath: '/about/',
      steward: steward,
    );

    return CivicLayout(
      title: 'About ${steward.siteName}',
      description:
          'About ${steward.siteName}: an independent public-interest rules guide maintained by ${steward.stewardName} with zero tracking, open citations, and tested accuracy.',
      safetySensitive: false,
      surface: 'reference',
      routePath: '/about/',
      canonicalPath: '/about/',
      assets: assets,
      jurisdiction: jurisdiction,
      states: states.isNotEmpty ? states : null,
      stateRoutes: stateRoutes,
      steward: steward,
      children: [
        h1([Component.text('About ${steward.siteName}')]),
        p(classes: 'cd-lead', [
          Component.text(
            '${steward.siteName} shows the next step and the proof you need, with the law behind it. It is an independent public-interest project, not a government agency or legal advice.',
          ),
        ]),
        div(classes: 'cd-card-stack', [
          const article(classes: 'cd-card', [
            h2([Component.text('How we help you reuse one benefit letter')]),
            p(classes: 'cd-clock-note', [
              Component.text(
                'Many laws let one approved benefit letter skip repeat income paperwork elsewhere, or require an agency to check its own records before asking you for pay stubs. Instead of storing personal data in a central database, CivicDesk runs 100% as static pages, giving you clear steps, printable legal cover slips, and local calendar reminders.',
              ),
            ]),
          ]),
          const article(classes: 'cd-card', [
            h2([Component.text('Open, tested public rules')]),
            p(classes: 'cd-clock-note', [
              Component.text('Inspired by Marina Nitze and Amira Boland\'s '),
              a(
                href: 'https://www.searchlightinstitute.org/research/integrated-benefits-our-vision-for-america-gov/',
                [Component.text('Searchlight Institute blueprint')],
              ),
              Component.text(
                ', CivicDesk builds every screen from open, machine-tested rules instead of prose guides that drift out of date. Read ',
              ),
              a(href: '/about/rebuild/', [
                Component.text('why we rebuilt from scratch & public changelog'),
              ]),
              Component.text('.'),
            ]),
          ]),
          const article(classes: 'cd-card', [
            h2([Component.text('Privacy & transparency')]),
            p(classes: 'cd-clock-note', [
              Component.text(
                'We save nothing you enter: zero cookies, zero analytics, zero third-party scripts, and outgoing links never tell other sites you came from here. Code is MIT-licensed and rules are CC BY 4.0.',
              ),
            ]),
          ]),
          article(classes: 'cd-card', [
            const h2([Component.text('Steward & rule corrections')]),
            p(classes: 'cd-clock-note', [
              Component.text('${steward.siteName} is maintained by '),
              strong([Component.text(steward.stewardName)]),
              const Component.text('. Spot an outdated deadline, fee, or agency mismatch? Email '),
              a(href: emailUrl, [Component.text(steward.stewardEmail)]),
              const Component.text(' or '),
              a(href: '${steward.repoUrl}/issues', const [
                Component.text('open a GitHub issue'),
              ]),
              const Component.text(
                ', and never include personal, medical, or case details. Every verified error is checked against primary ',
              ),
              const code([Component.text('.gov')]),
              const Component.text(
                ' or court sources, logged publicly, and added as an automated test so it stays fixed.',
              ),
            ]),
            p(classes: 'cd-clock-note', [
              const Component.text(
                'Helping residents as a 211 navigator, librarian, legal aid worker, or community partner? See the ',
              ),
              a(href: stateRoutes.helpersHref, const [
                Component.text('Helper guide & flyer'),
              ]),
              const Component.text('.'),
            ]),
          ]),
        ]),
      ],
    );
  }
}
