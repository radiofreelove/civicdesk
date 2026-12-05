import 'dart:convert';

import 'package:civicdesk_core/civicdesk_core.dart';
import 'package:test/test.dart';

void main() {
  group('QrEncoder (ISO/IEC 18004 Version 2-M)', () {
    test(
      'produces a valid, decodable 25x25 QR matrix with zero RS syndromes',
      () {
        const payload = 'https://civicdesk.net';
        final grid = QrEncoder.encodeVersion2M(payload);
        const size = 25;
        expect(grid.length, equals(size));
        expect(grid.every((row) => row.length == size), isTrue);
        expect(grid[17][8], isTrue);
        expect(grid[18][18], isTrue);

        const tlCoords = <(int, int)>[
          (8, 0),
          (8, 1),
          (8, 2),
          (8, 3),
          (8, 4),
          (8, 5),
          (8, 7),
          (8, 8),
          (7, 8),
          (5, 8),
          (4, 8),
          (3, 8),
          (2, 8),
          (1, 8),
          (0, 8),
        ];
        var fmt1 = 0;
        for (final (r, c) in tlCoords) {
          fmt1 = (fmt1 << 1) | (grid[r][c] ? 1 : 0);
        }
        var fmt2 = 0;
        for (var i = 0; i < 7; i++) {
          fmt2 = (fmt2 << 1) | (grid[size - 1 - i][8] ? 1 : 0);
        }
        for (var i = 0; i < 8; i++) {
          fmt2 = (fmt2 << 1) | (grid[8][size - 8 + i] ? 1 : 0);
        }
        expect(fmt1, equals(fmt2));

        final unmaskedFmt = fmt1 ^ 0x5412;
        var bchRem = unmaskedFmt;
        for (var bit = 14; bit >= 10; bit--) {
          if (((bchRem >> bit) & 1) != 0) {
            bchRem ^= 0x537 << (bit - 10);
          }
        }
        expect(bchRem, equals(0));
        final eccBits = (unmaskedFmt >> 13) & 0x3;
        final mask = (unmaskedFmt >> 10) & 0x7;
        expect(eccBits, equals(0)); // Level M

        bool isFunc(int r, int c) {
          if (r <= 8 && c <= 8) return true;
          if (r <= 8 && c >= size - 8) return true;
          if (r >= size - 8 && c <= 8) return true;
          if (r == 6 || c == 6) return true;
          if (r >= 16 && r <= 20 && c >= 16 && c <= 20) return true;
          return false;
        }

        bool evalMask(int m, int r, int c) => switch (m) {
          0 => (r + c) % 2 == 0,
          1 => r % 2 == 0,
          2 => c % 3 == 0,
          3 => (r + c) % 3 == 0,
          4 => ((r ~/ 2) + (c ~/ 3)) % 2 == 0,
          5 => ((r * c) % 2) + ((r * c) % 3) == 0,
          6 => (((r * c) % 2) + ((r * c) % 3)) % 2 == 0,
          _ => (((r + c) % 2) + ((r * c) % 3)) % 2 == 0,
        };

        final rawBits = <int>[];
        var upward = true;
        for (var col = size - 1; col >= 1; col -= 2) {
          if (col == 6) col--;
          for (var step = 0; step < size; step++) {
            final r = upward ? size - 1 - step : step;
            for (final c in [col, col - 1]) {
              if (!isFunc(r, c)) {
                rawBits.add(grid[r][c] != evalMask(mask, r, c) ? 1 : 0);
              }
            }
          }
          upward = !upward;
        }
        expect(rawBits.length, equals(44 * 8 + 7));

        final codewords = <int>[];
        for (var i = 0; i < 44; i++) {
          var cw = 0;
          for (var b = 0; b < 8; b++) {
            cw = (cw << 1) | rawBits[i * 8 + b];
          }
          codewords.add(cw);
        }

        int gfMul(int a, int b) {
          var res = 0;
          var aa = a;
          var bb = b;
          while (bb > 0) {
            if ((bb & 1) != 0) res ^= aa;
            aa <<= 1;
            if ((aa & 0x100) != 0) aa ^= 0x11d;
            bb >>= 1;
          }
          return res;
        }

        var root = 1;
        for (var s = 0; s < 16; s++) {
          var acc = 0;
          for (final cw in codewords) {
            acc = gfMul(acc, root) ^ cw;
          }
          expect(acc, equals(0));
          root = gfMul(root, 2);
        }

        final mode = (codewords[0] >> 4) & 0xf;
        expect(mode, equals(4));
        final len = ((codewords[0] & 0xf) << 4) | ((codewords[1] >> 4) & 0xf);
        expect(len, equals(payload.length));
        final decodedBytes = <int>[];
        for (var i = 0; i < len; i++) {
          final hi = codewords[1 + i] & 0xf;
          final lo = (codewords[2 + i] >> 4) & 0xf;
          decodedBytes.add((hi << 4) | lo);
        }
        expect(utf8.decode(decodedBytes), equals(payload));

        final svg = QrEncoder.renderSvg(payload, 'QR code');
        expect(svg, contains('fill="#FFFFFF"'));
        expect(svg, contains('fill="#0F172A"'));
      },
    );
  });

  group('resolveAsOfDate & JsonLogic', () {
    test(
      'defaults to current America/Los_Angeles date so 2027-01-01 cutover lands at Pacific midnight',
      () {
        // 00:05 PST on Jan 1, 2027 = 08:05Z.
        expect(
          resolveAsOfDate(nowUtc: DateTime.utc(2027, 1, 1, 8, 5)),
          equals('2027-01-01'),
        );
        // 00:05Z on Jan 1 is still 4:05 p.m. PST Dec 31 in Oregon.
        expect(
          resolveAsOfDate(nowUtc: DateTime.utc(2027, 1, 1, 0, 5)),
          equals('2026-12-31'),
        );
        expect(
          resolveAsOfDate(
            cliAsOf: '2026-12-31',
            nowUtc: DateTime.utc(2027, 1, 2),
          ),
          equals('2026-12-31'),
        );
        expect(
          () => resolveAsOfDate(cliAsOf: '2026-02-30'),
          throwsFormatException,
        );
      },
    );

    test('evaluates compound JSON Logic expressions', () {
      expect(
        JsonLogic.applyBool(
          {
            'and': [
              {
                '==': [
                  {'var': 'situation'},
                  'renewal',
                ],
              },
              {
                'in': [
                  {'var': 'renter_issue'},
                  ['eviction_notice', 'deposit'],
                ],
              },
            ],
          },
          {'situation': 'renewal', 'renter_issue': 'deposit'},
        ),
        isTrue,
      );
    });
  });

  group('Multi-state JurisdictionRegistry, ProofToken, Bridge & Rule Inheritance', () {
    test('resolves OR, WA, and UT jurisdictions and localized proof labels', () {
      expect(JurisdictionRegistry.fromRoutePath('/wa/renters/')?.code, 'us-wa');
      expect(JurisdictionRegistry.fromRoutePath('/ut/benefits/')?.code, 'us-ut');
      expect(JurisdictionRegistry.fromRoutePath('/or/family/')?.code, 'us-or');
      expect(JurisdictionRegistry.fromRoutePath('/open/'), isNull);

      expect(ProofToken.medicaid.labelForJurisdiction('us-or'), 'OHP / Medicaid');
      expect(
        ProofToken.medicaid.labelForJurisdiction('us-wa'),
        'Apple Health / Medicaid',
      );
      expect(ProofToken.medicaid.labelForJurisdiction('us-ut'), 'Utah Medicaid');
      expect(ProofToken.medicaid.labelForJurisdiction('us-fed'), 'Medicaid');

      expect(
        ProofToken.protectiveOrder.labelForJurisdiction('us-wa'),
        'Protection order (RCW 7.105)',
      );
      expect(
        ProofToken.protectiveOrder.labelForJurisdiction('us-ut'),
        'Protective order',
      );
      expect(
        () => JurisdictionRegistry.resolve('us-zz'),
        throwsArgumentError,
      );
    });

    test('projects federal LegalBridge state_overrides and disabled states', () {
      final fedBridge = LegalBridge.fromJson({
        'bridge_id': 'fed-sample',
        'display_order': 1,
        'rung': 6,
        'jurisdiction': 'us-fed',
        'from_proofs': ['medicaid'],
        'from_label': 'Active Medicaid',
        'to_program': 'sample',
        'to_label': 'Federal sample',
        'unlock_chip': 'Sample',
        'decision_mode': 'rule_bound',
        'cite': '42 C.F.R. § 435.916',
        'source_url': 'https://www.ecfr.gov/',
        'also_requires': 'Renewal due.',
        'official_url': 'https://www.medicaid.gov/',
        'official_label': 'Medicaid',
        'friction_bypassed': 'Auto renewal.',
        'cover_slip_text': 'Federal cover slip.',
        'effective_from': '2026-01-01',
        'last_verified': '2026-12-04',
        'state_overrides': {
          'us-wa': {
            'from_label': 'Active Apple Health',
            'official_url': 'https://www.wahealthplanfinder.org/',
            'official_label': 'Check Healthplanfinder',
          },
          'us-xx': {'enabled': false},
        },
      });

      expect(fedBridge.isEnabledForJurisdiction('us-wa'), isTrue);
      expect(fedBridge.isEnabledForJurisdiction('us-xx'), isFalse);
      final waProjected = fedBridge.forJurisdiction('us-wa');
      expect(waProjected.fromLabel, 'Active Apple Health');
      expect(waProjected.officialUrl, 'https://www.wahealthplanfinder.org/');
      expect(waProjected.toLabel, 'Federal sample');
    });

    test('inherits parent triage_questions and applies criterion_overrides', () {
      final parent = RuleWorkflow.fromJson({
        'workflow_id': 'us-fed-base',
        'abstract': true,
        'domain': 'benefits',
        'jurisdiction': 'us-fed',
        'jurisdiction_label': 'Federal',
        'slug': 'fed/base',
        'title': 'Base',
        'short_title': 'Base',
        'summary_line': 'Base summary.',
        'icon': 'health',
        'safety_sensitive': false,
        'effective_from': '2026-01-01',
        'last_verified': '2026-12-04',
        'triage_questions': [
          {
            'id': 'q1',
            'prompt': 'Pick one?',
            'options': [
              {'value': 'a', 'label': 'Option A', 'icon': 'check'},
              {'value': 'b', 'label': 'Option B', 'icon': 'shield'},
            ],
          },
        ],
        'criteria': [
          {
            'id': 'fed_c1',
            'authority_layer': 'regulation',
            'cite': '42 C.F.R. § 435.916',
            'source_url': 'https://www.ecfr.gov/',
            'source_retrieved': '2026-12-04',
            'decision_mode': 'rule_bound',
            'verification': {
              'fact_ref': 'household_tax_income',
              'legally_sufficient': 'Hub match.',
              'proof_required': <Object?>[],
            },
            'when': {
              '==': [
                {'var': 'q1'},
                'a',
              ],
            },
            'clocks': <Object?>[],
            'unlocks_bridges': <Object?>[],
            'action_step': {
              'order': 1,
              'label': 'Check portal',
              'fee_label': '\$0',
              'channels': ['online'],
              'official_url': 'https://www.medicaid.gov/',
              'official_label': 'Medicaid',
              'cover_slip_note': 'Federal note.',
            },
          },
        ],
      });

      final child = RuleWorkflow.fromJson({
        'workflow_id': 'us-wa-child',
        'extends': 'us-fed-base',
        'abstract': false,
        'home_order': 1,
        'domain': 'benefits',
        'jurisdiction': 'us-wa',
        'jurisdiction_label': 'Washington',
        'slug': 'wa/benefits',
        'title': 'Washington Benefits',
        'short_title': 'Benefits',
        'summary_line': 'WA summary.',
        'icon': 'health',
        'safety_sensitive': false,
        'effective_from': '2026-01-01',
        'last_verified': '2026-12-04',
        'triage_questions': <Object?>[],
        'criteria': <Object?>[],
        'criterion_overrides': [
          {
            'id': 'fed_c1',
            'cite': '42 C.F.R. § 435.916; WAC 182-504-0035',
            'label': 'Check Washington Healthplanfinder',
            'official_url': 'https://www.wahealthplanfinder.org/',
            'official_label': 'Open Healthplanfinder',
            'cover_slip_note': 'WA cover slip.',
          },
        ],
      });

      final wa = resolveWorkflowInheritance(child, {
        parent.workflowId: parent,
        child.workflowId: child,
      });
      expect(wa.triageQuestions.length, 1);
      expect(wa.triageQuestions.first.id, 'q1');
      expect(wa.criteria.single.cite, '42 C.F.R. § 435.916; WAC 182-504-0035');
      expect(
        wa.criteria.single.actionStep.label,
        'Check Washington Healthplanfinder',
      );
      expect(
        wa.criteria.single.actionStep.officialUrl,
        'https://www.wahealthplanfinder.org/',
      );
    });
  });
}
