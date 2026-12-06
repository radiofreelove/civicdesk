import 'package:civicdesk_core/civicdesk_core.dart';
import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import '../components/civic_layout.dart';
import '../components/icon_svg.dart';
import '../components/web_helpers.dart';

/// Public transparency note & changelog explaining why CivicDesk rebuilt from
/// scratch around the Searchlight Institute 4-pillar architecture (`/about/rebuild/`).
class RebuildNotePage extends StatelessComponent {
  const RebuildNotePage({
    required this.assets,
    required this.workflowCount,
    required this.bridgeCount,
    required this.caseCount,
    this.jurisdiction = JurisdictionRegistry.defaultJurisdiction,
    this.states = const [],
    this.stateRoutes = StateRoutePaths.singleStateRoot,
    this.steward = JurisdictionRegistry.steward,
    super.key,
  });

  final AssetPaths assets;
  final int workflowCount;
  final int bridgeCount;
  final int caseCount;
  final JurisdictionConfig jurisdiction;
  final List<JurisdictionConfig> states;
  final StateRoutePaths stateRoutes;
  final SiteStewardConfig steward;

  @override
  Component build(BuildContext context) {
    return CivicLayout(
      title: 'Why CivicDesk Rebuilt & Public Changelog',
      description:
          'Why ${steward.siteName} rebuilt from scratch around open, tested rules for Oregon, Washington, and Utah, free privacy-first static hosting, and our public changelog.',
      safetySensitive: false,
      surface: 'reference',
      routePath: '/about/rebuild/',
      canonicalPath: '/about/rebuild/',
      assets: assets,
      jurisdiction: jurisdiction,
      states: states.isNotEmpty ? states : null,
      stateRoutes: stateRoutes,
      steward: steward,
      children: [
        const h1([Component.text('Why CivicDesk rebuilt from scratch')]),
        p(classes: 'cd-lead', [
          Component.text(
            'We replaced hand-edited prose guides with $workflowCount tested open-rule guides, $bridgeCount benefit-letter bridges (10 in OR, 9 in WA, 8 in UT), and $caseCount automated scenario tests across Oregon, Washington, and Utah.',
          ),
        ]),
        const div(classes: 'cd-card-stack', [
          article(classes: 'cd-card', [
            h2([Component.text('1. Why prose guides fail residents')]),
            p(classes: 'cd-clock-note', [
              Component.text(
                'Most benefit and legal sites bury rules inside long articles and page templates. When laws change on January 1, courts pause a rule, or an office asks for paperwork the law does not require, static articles quietly fall out of date.',
              ),
            ]),
            p(classes: 'cd-clock-note', [
              Component.text(
                'CivicDesk rebuilt from scratch around Marina Nitze and Amira Boland\'s ',
              ),
              a(
                href:
                    'https://www.searchlightinstitute.org/research/integrated-benefits-our-vision-for-america-gov/',
                [Component.text('Searchlight Institute 4-pillar blueprint')],
              ),
              Component.text(
                ': (1) open, date-stamped legal rules checked by a shared rule engine, (2) plain maps comparing how programs count income and household size, (3) a catalog showing where one benefit letter skips repeat checks, and (4) automated resident-scenario tests that block broken updates.',
              ),
            ]),
          ]),
          article(classes: 'cd-card', [
            h2([
              Component.text(
                '2. Free static hosting & strict privacy',
              ),
            ]),
            p(classes: 'cd-clock-note', [
              Component.text(
                'People facing eviction, safety planning, benefit renewals, or ID updates should not have to trade personal data for clear rules. CivicDesk runs as pre-built static pages on Cloudflare\'s free tier: no database, no accounts, no cookies, no browser storage, no analytics, and outgoing links never tell other sites you came from here.',
              ),
            ]),
            p(classes: 'cd-clock-note', [
              Component.text(
                'Older civicdesk.net links (/medicaid/*, /id-records/*, /bridges/*, /helpers/*) automatically redirect to their new pages so printed handouts, library bookmarks, and 211 links keep working.',
              ),
            ]),
          ]),
          article(id: 'changelog', classes: 'cd-card', [
            h2([Component.text('3. Public changelog')]),
            ul(classes: 'cd-compare-list', [
              li(classes: 'cd-compare-item', [
                h3([
                  Component.text(
                    'Dec 2026 (Phase 3C): Static attestation spec, bilingual slips & cutover note',
                  ),
                ]),
                p(classes: 'cd-clock-note', [
                  Component.text(
                    'Published an open static format for digital benefit proof (/v1/attestations/ using standard verifiable-credential schemas and sample test keys), English and Spanish printable legal cover slips, automatic redirects for older links, and this public note.',
                  ),
                ]),
              ]),
              li(classes: 'cd-compare-item', [
                h3([
                  Component.text(
                    'Dec 2026 (Phase 3A & 3B): Multi-state Oregon, Washington & Utah launch',
                  ),
                ]),
                p(classes: 'cd-clock-note', [
                  Component.text(
                    'Added Washington (Apple Health, Basic Food, HB 1217 rent cap, RCW 59.18.640 right to counsel, GR 34 fee waivers, RCW 7.105 protection orders) and Utah (Utah Medicaid/DWS, 3-business-day eviction notices with the Pioneer Day holiday calendar, Title 81 family law, § 57-17-5 deposit notice, Safe at Home address protection), plus the simple state picker at / and in the offline app.',
                  ),
                ]),
              ]),
              li(classes: 'cd-compare-item', [
                h3([
                  Component.text(
                    'Dec 2026 (Phase 2.5A & 2.5B): Oregon statutory expansion & prep sheets',
                  ),
                ]),
                p(classes: 'cd-clock-note', [
                  Component.text(
                    r'Added 7-day urgent SNAP, 29-county work-rule exemptions, split Oregon eviction notices (10-day, 13-day, 30-day, 90-day, and 24-hour/lockout), 2026 SB 1523 and HB 4123 renter protections, Portland relocation rules, $0 stalking and abuse protection orders, Oregon address confidentiality, Form OHA 2673, $0 homeless ID and birth-record waivers, and plain court prep sheets.',
                  ),
                ]),
              ]),
              li(classes: 'cd-compare-item', [
                h3([
                  Component.text(
                    'Nov 2026 (Phase 1 & Phase 2): Clean-slate Searchlight foundation',
                  ),
                ]),
                p(classes: 'cd-clock-note', [
                  Component.text(
                    'Launched the open-rule website builder, offline mobile and desktop app, high-contrast Light and Dark themes, private printable packet builder (only what the form legally requires), and the public agency drift log.',
                  ),
                ]),
              ]),
            ]),
          ]),
        ]),
        const div(classes: 'cd-tools-row', [
          a(href: '/about/', classes: 'cd-btn cd-btn-secondary', [
            IconSvg('arrow_left', small: true),
            span([Component.text('Back to About')]),
          ]),
          a(href: '/open/', classes: 'cd-btn cd-btn-secondary', [
            IconSvg('book', small: true),
            span([Component.text('Open rules & /v1/ API')]),
          ]),
        ]),
      ],
    );
  }
}
