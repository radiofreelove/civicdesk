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
}
