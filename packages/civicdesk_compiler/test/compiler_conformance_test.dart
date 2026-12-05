import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:civicdesk_compiler/civicdesk_compiler.dart';
import 'package:civicdesk_core/civicdesk_core.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

String _resolveRepoRoot() {
  var dir = Directory.current;
  while (true) {
    if (Directory(p.join(dir.path, 'registry')).existsSync()) {
      return dir.path;
    }
    final parent = dir.parent;
    if (parent.path == dir.path) {
      throw StateError(
        'Could not locate CivicDesk repo root containing registry/',
      );
    }
    dir = parent;
  }
}

void main() {
  final root = _resolveRepoRoot();
  final reg = loadAndValidateRegistry(root, asOf: '2026-11-30');

  group(
    'Searchlight 4-Pillar Registry & Executable Conformance Suites (Dart 3.14)',
    () {
      test('loads valid facts, concepts, bridges, workflows, and >=44 conformance cases', () {
        expect(reg.facts.length, greaterThanOrEqualTo(11));
        expect(reg.concepts.length, greaterThanOrEqualTo(2));
        expect(
          reg.concepts['income']?.programs.length,
          greaterThanOrEqualTo(6),
        );
        expect(
          reg.concepts['household']?.programs.length,
          greaterThanOrEqualTo(6),
        );
        expect(reg.bridges.length, equals(10));
        expect(reg.resolvedWorkflows.length, equals(6));
        expect(reg.suites.length, equals(5));
        final totalCases = reg.suites.fold<int>(
          0,
          (sum, s) => sum + s.cases.length,
        );
        expect(totalCases, greaterThanOrEqualTo(44));
      });

      test(
        'resolves layer-cake extends: and replaces: inheritance cleanly',
        () {
          final orBenefits = reg.resolvedWorkflows['us-or-benefits-core'];
          expect(orBenefits, isNotNull);
          final ids = [for (final c in orBenefits!.criteria) c.id];
          expect(ids, contains('fed_ex_parte_data_first'));
          expect(ids, contains('or_oha_hearing_route'));
          expect(ids, isNot(contains('fed_fair_hearing_aid_pending')));
          expect(ids, contains('or_one_renewal_channel'));

          final badChild = reg.rawWorkflows['us-or-benefits-core']!.copyWith(
            workflowId: 'bad-child',
            criteria: [
              orBenefits.criteria.first.copyWith(
                id: 'bad_override',
                replaces: 'non_existent_parent_criterion',
              ),
            ],
          );
          final tempMap = {...reg.rawWorkflows, 'bad-child': badChild};
          expect(
            () => resolveWorkflowInheritance(badChild, tempMap),
            throwsA(
              isA<StateError>().having(
                (e) => e.message,
                'message',
                contains('replaces unknown parent criterion'),
              ),
            ),
          );
        },
      );

      test('passes 100% of executable conformance scenarios', () {
        for (final suite in reg.suites) {
          final failures = runConformanceSuite(
            suite,
            reg.resolvedWorkflows,
            reg.bridges,
          );
          expect(failures, isEmpty, reason: failures.join('\n'));
        }
      });

      test('enforces workflow and criterion-level temporal effective_from / effective_to bounds', () {
        expect(isEffectiveOn('2026-01-01', null, '2026-11-30'), isTrue);
        expect(
          isEffectiveOn('2026-01-01', '2026-06-01', '2026-11-30'),
          isFalse,
        );
        expect(isEffectiveOn('2027-01-01', null, '2026-11-30'), isFalse);

        final renters = reg.resolvedWorkflows['us-or-renters-core']!;
        final beforeEffective = evaluateWorkflow(
          renters,
          const {
            'renter_issue': 'eviction_notice',
            'notice_type': 'nonpayment',
            'has_benefit_letter': 'yes',
          },
          '2025-01-01',
          reg.bridges,
        );
        expect(beforeEffective.matchedCriteriaIds, isEmpty);

        final cap2026 = evaluateWorkflow(
          renters,
          const {'renter_issue': 'rent_increase'},
          '2026-12-31',
          reg.bridges,
        );
        expect(
          cap2026.matchedCriteriaIds,
          equals([
            'or_rent_increase_cap_2026',
            'or_portland_rent_relocation_intersection',
          ]),
        );

        final cap2027 = evaluateWorkflow(
          renters,
          const {'renter_issue': 'rent_increase'},
          '2027-01-01',
          reg.bridges,
        );
        expect(
          cap2027.matchedCriteriaIds,
          equals([
            'or_rent_increase_cap_2027',
            'or_portland_rent_relocation_intersection',
          ]),
        );

        final sb690Active = evaluateWorkflow(
          renters,
          const {
            'renter_issue': 'eviction_court',
            'has_benefit_letter': 'yes',
          },
          '2027-09-27',
          reg.bridges,
        );
        expect(
          sb690Active.matchedCriteriaIds,
          contains('or_fed_infant_ohp_hrsn_stay'),
        );
        expect(
          sb690Active.unlockedBridgeIds,
          contains('or-ohp-hrsn-eviction-stay'),
        );

        final sb690Sunset = evaluateWorkflow(
          renters,
          const {
            'renter_issue': 'eviction_court',
            'has_benefit_letter': 'yes',
          },
          '2027-09-28',
          reg.bridges,
        );
        expect(
          sb690Sunset.matchedCriteriaIds,
          isNot(contains('or_fed_infant_ohp_hrsn_stay')),
        );
        expect(
          sb690Sunset.unlockedBridgeIds,
          isNot(contains('or-ohp-hrsn-eviction-stay')),
        );

        final benefits = reg.resolvedWorkflows['us-or-benefits-core']!;
        final preRule = evaluateWorkflow(
          benefits,
          const {'situation': 'renewal', 'renewal_group': 'expansion_19_64'},
          '2026-07-01',
          reg.bridges,
        );
        expect(
          preRule.matchedCriteriaIds,
          isNot(contains('fed_2027_community_engagement_litigation')),
        );
      });

      test('gates conditional bridge unlocks on unlock_if and preserves potential bridges', () {
        final renters = reg.resolvedWorkflows['us-or-renters-core']!;
        final withoutLetter = evaluateWorkflow(
          renters,
          const {
            'renter_issue': 'eviction_notice',
            'notice_type': 'nonpayment',
            'has_benefit_letter': 'no',
          },
          '2026-11-30',
          reg.bridges,
        );
        expect(withoutLetter.unlockedBridgeIds, isEmpty);
        expect(
          withoutLetter.potentialBridgeIds,
          equals(['or-court-fee-waiver']),
        );

        final withLetter = evaluateWorkflow(
          renters,
          const {
            'renter_issue': 'eviction_notice',
            'notice_type': 'nonpayment',
            'has_benefit_letter': 'yes',
          },
          '2026-11-30',
          reg.bridges,
        );
        expect(withLetter.unlockedBridgeIds, equals(['or-court-fee-waiver']));
        expect(withLetter.potentialBridgeIds, isEmpty);

        final family = reg.resolvedWorkflows['us-or-family-core']!;
        final childSupportNoLetter = evaluateWorkflow(
          family,
          const {
            'family_issue': 'child_support',
            'has_support_benefit_letter': 'no',
          },
          '2026-11-30',
          reg.bridges,
        );
        expect(childSupportNoLetter.unlockedBridgeIds, isEmpty);
        expect(
          childSupportNoLetter.potentialBridgeIds,
          equals(['or-benefits-child-support-relief']),
        );

        final childSupportWithLetter = evaluateWorkflow(
          family,
          const {
            'family_issue': 'child_support',
            'has_support_benefit_letter': 'yes',
          },
          '2026-11-30',
          reg.bridges,
        );
        expect(
          childSupportWithLetter.unlockedBridgeIds,
          equals(['or-benefits-child-support-relief']),
        );

        final safety = reg.resolvedWorkflows['us-or-safety-options']!;
        final fapaResult = evaluateWorkflow(
          safety,
          const {'safety_goal': 'fapa_order'},
          '2026-11-30',
          reg.bridges,
        );
        expect(
          fapaResult.unlockedBridgeIds,
          equals(['or-fapa-housing-support-shield']),
        );
      });

      test(
        'computes Rung 5 & 6 Keystone bridges in deterministic display_order',
        () {
          final snapUnlocked = findUnlockedBridgesByProofs(
            const [ProofToken.snap],
            reg.bridges.values,
            '2026-11-30',
          );
          expect(
            [for (final b in snapUnlocked) b.bridgeId],
            equals([
              'fed-wic-adjunct',
              'or-court-fee-waiver',
              'fed-school-meals-summer-ebt',
              'fed-hud-hotma-safe-harbor',
            ]),
          );

          final medicaidUnlocked = findUnlockedBridgesByProofs(
            const [ProofToken.medicaid],
            reg.bridges.values,
            '2026-11-30',
          );
          expect(
            [for (final b in medicaidUnlocked) b.bridgeId],
            containsAll([
              'or-court-fee-waiver',
              'or-ohp-hrsn-eviction-stay',
              'or-benefits-child-support-relief',
            ]),
          );

          final medicaidAfterSunset = findUnlockedBridgesByProofs(
            const [ProofToken.medicaid],
            reg.bridges.values,
            '2027-09-28',
          );
          expect(
            [for (final b in medicaidAfterSunset) b.bridgeId],
            isNot(contains('or-ohp-hrsn-eviction-stay')),
          );

          final fapaUnlocked = findUnlockedBridgesByProofs(
            const [ProofToken.protectiveOrder],
            reg.bridges.values,
            '2026-11-30',
          );
          expect(
            [for (final b in fapaUnlocked) b.bridgeId],
            equals(['or-fapa-housing-support-shield']),
          );

          final mspUnlocked = findUnlockedBridgesByProofs(
            const [ProofToken.msp],
            reg.bridges.values,
            '2026-11-30',
          );
          expect([
            for (final b in mspUnlocked) b.bridgeId,
          ], equals(['fed-msp-part-d-lis']));

          final liheapUnlocked = findUnlockedBridgesByProofs(
            const [ProofToken.liheap],
            reg.bridges.values,
            '2026-11-30',
          );
          expect([
            for (final b in liheapUnlocked) b.bridgeId,
          ], equals(['fed-renter-weatherization']));
        },
      );

      test('enforces Question Protocol and oververification demand lint', () {
        final renters = reg.resolvedWorkflows['us-or-renters-core']!;
        final redundantWorkflow = renters.copyWith(
          workflowId: 'redundant-test',
          triageQuestions: const [
            TriageQuestion(
              id: 'dummy_q',
              prompt: 'Does this question change anything?',
              options: [
                TriageOption(
                  value: 'a',
                  label: 'Option A',
                  icon: IconName.check,
                ),
                TriageOption(
                  value: 'b',
                  label: 'Option B',
                  icon: IconName.shield,
                ),
              ],
            ),
          ],
          criteria: [
            renters.criteria.first.copyWith(
              when: {
                'in': [
                  {'var': 'dummy_q'},
                  ['a', 'b'],
                ],
              },
            ),
          ],
        );
        expect(
          () => assertQuestionProtocol(
            redundantWorkflow,
            reg.bridges,
            '2026-11-30',
          ),
          throwsA(
            isA<StateError>().having(
              (e) => e.message,
              'message',
              contains('Question Protocol violation'),
            ),
          ),
        );

        expect(
          oververificationDemandRegex.hasMatch(
            'Buildings built less than 15 years ago are exempt from the cap.',
          ),
          isFalse,
        );
        expect(
          oververificationDemandRegex.hasMatch(
            'Agencies cannot demand extra pay stubs when electronic data already matches.',
          ),
          isTrue,
        );
      });

      test('generates a valid 32x32 PNG-in-ICO favicon', () {
        final ico = buildFaviconIco();
        final bd = ByteData.sublistView(ico);
        expect(bd.getUint16(0, Endian.little), equals(0));
        expect(bd.getUint16(2, Endian.little), equals(1));
        expect(bd.getUint16(4, Endian.little), equals(1));
        expect(ico[6], equals(32));
        expect(ico[7], equals(32));
        expect(
          ico.sublist(22, 30),
          equals([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]),
        );
      });

      test('keeps apps/civicdesk_app/assets/registry_bundle.json in sync with registry/', () {
        final bundleFile = File(
          p.join(
            root,
            'apps',
            'civicdesk_app',
            'assets',
            'registry_bundle.json',
          ),
        );
        expect(bundleFile.existsSync(), isTrue);
        final bundle = CivicRegistryBundle.fromJson(
          jsonDecode(bundleFile.readAsStringSync()) as Map<String, Object?>,
        );
        final concreteWorkflows =
            reg.resolvedWorkflows.values.where((w) => !w.isAbstract).toList()
              ..sort(
                (a, b) => (a.homeOrder ?? 99).compareTo(b.homeOrder ?? 99),
              );
        final bridgesList = reg.bridges.values.toList()
          ..sort((a, b) => a.displayOrder.compareTo(b.displayOrder));

        expect(bundle.conformanceCasesPassed, greaterThanOrEqualTo(55));
        expect(reg.forms.length, equals(7));
        expect(reg.driftEntries.length, equals(4));

        expect(
          jsonEncode([for (final w in bundle.workflows) w.toJson()]),
          equals(jsonEncode([for (final w in concreteWorkflows) w.toJson()])),
        );
        expect(
          jsonEncode([for (final b in bundle.bridges) b.toJson()]),
          equals(jsonEncode([for (final b in bridgesList) b.toJson()])),
        );
        expect(
          jsonEncode([for (final f in bundle.facts) f.toJson()]),
          equals(jsonEncode([for (final f in reg.facts.values) f.toJson()])),
        );
        expect(
          jsonEncode([for (final c in bundle.concepts) c.toJson()]),
          equals(jsonEncode([for (final c in reg.concepts.values) c.toJson()])),
        );
        final regFormsSorted = reg.forms.values.toList()
          ..sort((a, b) => a.formId.compareTo(b.formId));
        expect(
          jsonEncode([for (final f in bundle.forms) f.toJson()]),
          equals(jsonEncode([for (final f in regFormsSorted) f.toJson()])),
        );
        expect(
          jsonEncode([for (final d in bundle.driftEntries) d.toJson()]),
          equals(jsonEncode([for (final d in reg.driftEntries) d.toJson()])),
        );
      });

      test(
        'resolveCommitShortSha checks WORKERS_CI_COMMIT_SHA and CF_PAGES_COMMIT_SHA before git rev-parse',
        () {
          expect(
            CivicSiteBuilder.resolveCommitShortSha(
              rootDir: root,
              environment: const {
                'WORKERS_CI_COMMIT_SHA':
                    '43BE1AF90123456789ABCDEF0123456789ABCDEF',
                'CF_PAGES_COMMIT_SHA':
                    'deadbeef0123456789abcdef0123456789abcdef',
              },
              allowGitFallback: false,
              fallbackHash: 'fallback',
            ),
            equals('43be1af9'),
          );
          expect(
            CivicSiteBuilder.resolveCommitShortSha(
              rootDir: root,
              environment: const {
                'WORKERS_CI_COMMIT_SHA': '',
                'CF_PAGES_COMMIT_SHA':
                    'deadbeef0123456789abcdef0123456789abcdef',
              },
              allowGitFallback: false,
              fallbackHash: 'fallback',
            ),
            equals('deadbeef'),
          );
          final gitResolved = CivicSiteBuilder.resolveCommitShortSha(
            rootDir: root,
            environment: const {},
            fallbackHash: 'fallback',
          );
          expect(RegExp(r'^[0-9a-f]{7,8}$').hasMatch(gitResolved), isTrue);
          expect(gitResolved, isNot(equals('fallback')));
          expect(
            CivicSiteBuilder.resolveCommitShortSha(
              rootDir: root,
              environment: const {'WORKERS_CI_COMMIT_SHA': 'not-a-sha'},
              allowGitFallback: false,
              fallbackHash: 'f00dbabe',
            ),
            equals('f00dbabe'),
          );
        },
      );

      test(
        'registry forms scope benefit deeming strictly and avoid duplicate statutory citations in titles',
        () {
          final deemingFormIds = [
            for (final f in reg.forms.values)
              if (f.usesBenefitDeeming) f.formId,
          ]..sort();
          expect(
            deemingFormIds,
            equals(['or-ojd-fee-waiver', 'or-wic-adjunct-transfer']),
          );
          final duplicateCiteRe = RegExp(
            r'\((?:[^()]|\([^()]*\))*(?:ORS|OAR|C\.F\.R\.|U\.S\.C\.)(?:[^()]|\([^()]*\))*\)\s*\(',
          );
          for (final form in reg.forms.values) {
            expect(
              duplicateCiteRe.hasMatch(form.displayHeading),
              isFalse,
              reason:
                  '${form.formId} has duplicate citation in "${form.displayHeading}"',
            );
            expect(
              RegExp(
                r'\((?:[^()]|\([^()]*\))*(?:ORS|OAR|C\.F\.R\.|U\.S\.C\.)(?:[^()]|\([^()]*\))*\)',
              ).hasMatch(form.title),
              isFalse,
              reason:
                  '${form.formId} title "${form.title}" should omit citation already carried in cite "${form.cite}"',
            );
          }
        },
      );

      test(
        'emits valid UTF-8 sitemap.xml, crawler-welcoming robots.txt, and validates 1200x630 <= 25 KB og-card.png',
        () {
          expect(
            CivicSiteBuilder.canonicalOrigin,
            equals('https://civicdesk.net'),
          );
          expect(
            JurisdictionRegistry.steward.siteOrigin,
            equals(CivicSiteBuilder.canonicalOrigin),
          );

          final sitemap = CivicSiteBuilder.buildSitemapXml(
            routes: const [
              '/',
              '/or/renters/',
              '/or/safety-options/',
              '/bridges/',
              '/open/',
              '/about/',
              '/helpers/',
              '/helpers/flyer/',
              '/404.html',
            ],
            asOf: '2026-12-04',
          );
          expect(
            sitemap,
            startsWith('<?xml version="1.0" encoding="UTF-8"?>\n'),
          );
          expect(
            sitemap,
            contains('<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">'),
          );
          expect(sitemap, contains('<loc>https://civicdesk.net/</loc>'));
          expect(
            sitemap,
            contains('<loc>https://civicdesk.net/or/renters/</loc>'),
          );
          expect(
            sitemap,
            contains('<loc>https://civicdesk.net/or/safety-options/</loc>'),
          );
          expect(
            sitemap,
            contains('<loc>https://civicdesk.net/helpers/flyer/</loc>'),
          );
          expect(sitemap, contains('<lastmod>2026-12-04</lastmod>'));
          expect(sitemap, isNot(contains('404.html')));

          final robots = CivicSiteBuilder.buildRobotsTxt();
          expect(robots, contains('User-agent: *'));
          expect(robots, contains('Allow: /'));
          expect(robots, contains('Sitemap: https://civicdesk.net/sitemap.xml'));
          expect(robots, contains('https://civicdesk.net/llms.txt'));
          expect(robots, contains('https://civicdesk.net/v1/index.json'));
          expect(robots.toLowerCase(), isNot(contains('<html')));

          final ogCardFile = File(
            p.join(root, 'site-root', 'assets', 'og-card.png'),
          );
          expect(ogCardFile.existsSync(), isTrue);
          final bytes = ogCardFile.readAsBytesSync();
          expect(bytes.length, lessThanOrEqualTo(25 * 1024));
          expect(
            bytes.sublist(0, 8),
            equals([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]),
          );
          final bd = ByteData.sublistView(bytes);
          expect(bd.getUint32(16), equals(1200));
          expect(bd.getUint32(20), equals(630));
        },
      );
    },
  );
}
