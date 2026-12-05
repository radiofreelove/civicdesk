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
    this.stateRoutes = StateRoutePaths.singleStateRoot,
    this.steward = JurisdictionRegistry.steward,
    super.key,
  });

  final AssetPaths assets;
  final int workflowCount;
  final int bridgeCount;
  final int caseCount;
  final JurisdictionConfig jurisdiction;
  final StateRoutePaths stateRoutes;
  final SiteStewardConfig steward;

  @override
  Component build(BuildContext context) {
    return CivicLayout(
      title: 'Why CivicDesk Rebuilt & Public Changelog',
      description:
          'Why ${steward.siteName} rebuilt from scratch around executable open rules, zero-PII static hosting, multi-state Oregon, Washington, and Utah overlays, and our public changelog.',
      safetySensitive: false,
      surface: 'reference',
      routePath: '/about/rebuild/',
      canonicalPath: '/about/rebuild/',
      assets: assets,
      jurisdiction: jurisdiction,
      stateRoutes: stateRoutes,
      steward: steward,
      children: [
        const h1([Component.text('Why CivicDesk rebuilt from scratch')]),
        p(classes: 'cd-lead', [
          Component.text(
            'We replaced hand-edited prose guides with $workflowCount executable open-rule workflows, $bridgeCount statutory bridges (shared federal + state rules: 10 in OR, 9 in WA, 8 in UT), and $caseCount automated scenario tests across Oregon, Washington, and Utah.',
          ),
        ]),
        const div(classes: 'cd-card-stack', [
          article(classes: 'cd-card', [
            h2([Component.text('1. Why prose guides fail residents')]),
            p(classes: 'cd-clock-note', [
              Component.text(
                'Traditional legal and benefit websites mix legal rules directly into prose paragraphs and UI templates. When statutes change on January 1, federal court stays pause agency rules, or front-counter staff ask for extra paperwork not required by law, static articles silently drift out of date.',
              ),
            ]),
            p(classes: 'cd-clock-note', [
              Component.text(
                'CivicDesk rebuilt from a clean slate around Marina Nitze and Amira Boland\'s ',
              ),
              a(
                href:
                    'https://www.searchlightinstitute.org/research/integrated-benefits-our-vision-for-america-gov/',
                [Component.text('Searchlight Institute 4-pillar blueprint')],
              ),
              Component.text(
                ': (1) Open YAML rules evaluated by a pure Dart JSON Logic engine with effective dates, (2) cross-program income and household reconciliation maps, (3) a zero-PII authoritative fact and Rung 5/6 bridge catalog, and (4) automated conformance tests that block broken builds.',
              ),
            ]),
          ]),
          article(classes: 'cd-card', [
            h2([
              Component.text(
                '2. Zero-cost static hosting & zero-PII guarantees',
              ),
            ]),
            p(classes: 'cd-clock-note', [
              Component.text(
                'Residents facing eviction, domestic safety planning, benefit renewals, or identity updates should never have to trade personal data for clear rules. CivicDesk ships 100% as pre-rendered Cloudflare Workers Static Assets (\$0 compute, zero databases, zero cookies, zero localStorage or sessionStorage, zero analytics, Referrer-Policy: no-referrer, and Permissions-Policy: camera=()).',
              ),
            ]),
            p(classes: 'cd-clock-note', [
              Component.text(
                'Legacy civicdesk.net paths (/medicaid/*, /id-records/*, /bridges/*, /helpers/*) forward via clean 301 redirects so existing legal-aid handouts, library bookmarks, and 211 links keep working without interruption.',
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
                    'Published the pure-static Horizon 2 Open Benefit Attestation Profile (/v1/attestations/ with SD-JWT VC, W3C VC 2.0, and Bitstring Status List Draft 2020-12 schemas plus deterministic ES256 test vectors), English/Spanish printable legal cover slips, legacy 301 redirects, and this transparency note.',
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
                    'Added Washington (Apple Health, Basic Food, HB 1217 rent cap, RCW 59.18.640 Right to Counsel, GR 34 waivers, RCW 7.105 orders) and Utah (Utah Medicaid/DWS, 3-business-day unlawful detainer & Pioneer Day holiday calendar, Title 81 family law, Sec. 57-17-5 deposit notice, Safe at Home ACP) alongside the <35-word State Front Door (/) and Flutter state switcher.',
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
                    r'Added 7-day Expedited SNAP, 29-county ABAWD rules, split Oregon eviction notices (10d/13d, 30d, 90d, 24h/lockout), 2026 SB 1523 & HB 4123 protections, Portland 10%+ relocation intersection, SAPO/Stalking/EPPDAPA $0 orders, Oregon DOJ ACP, Form OHA 2673, $0 homeless ID/birth waivers, and honest box-by-box court prep sheets.',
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
                    'Launched the pure-Dart rule compiler, Jaspr static web renderer, standalone Flutter 3.50 offline app, WCAG 2.2 AA + 7:1 AAA Courthouse Stone/Night themes, OOTS minimal-disclosure packet workspace, and public agency Drift Log.',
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
