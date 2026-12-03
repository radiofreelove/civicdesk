import 'dart:convert';

/// Pure Dart ISO/IEC 18004 QR Version 2-M (25x25 modules, ECC level M) encoder
/// and crisp SVG renderer with a fixed `#FFFFFF` quiet zone for reliable camera
/// scanning in both Light and Dark themes.
abstract final class QrEncoder {
  static int _gfMul(int a, int b) {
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

  static List<int> _rsEncode(List<int> data, int ecLen) {
    var gen = <int>[1];
    var root = 1;
    for (var i = 0; i < ecLen; i++) {
      final next = List<int>.filled(gen.length + 1, 0);
      for (var j = 0; j < gen.length; j++) {
        next[j] ^= gen[j];
        next[j + 1] ^= _gfMul(gen[j], root);
      }
      gen = next;
      root = _gfMul(root, 2);
    }
    final rem = List<int>.filled(ecLen, 0);
    for (final byte in data) {
      final factor = byte ^ rem[0];
      for (var i = 0; i < ecLen - 1; i++) {
        rem[i] = rem[i + 1];
      }
      rem[ecLen - 1] = 0;
      for (var i = 0; i < ecLen; i++) {
        rem[i] ^= _gfMul(gen[i + 1], factor);
      }
    }
    return rem;
  }

  static int _computeFormatBitsM(int mask) {
    final data5 = (0x00 << 3) | (mask & 0x7); // ECC level M = 00
    var rem = data5 << 10;
    for (var bit = 14; bit >= 10; bit--) {
      if (((rem >> bit) & 1) != 0) {
        rem ^= 0x537 << (bit - 10);
      }
    }
    return ((data5 << 10) | rem) ^ 0x5412;
  }

  static bool _maskBit(int mask, int r, int c) => switch (mask) {
    0 => (r + c) % 2 == 0,
    1 => r % 2 == 0,
    2 => c % 3 == 0,
    3 => (r + c) % 3 == 0,
    4 => ((r ~/ 2) + (c ~/ 3)) % 2 == 0,
    5 => ((r * c) % 2) + ((r * c) % 3) == 0,
    6 => (((r * c) % 2) + ((r * c) % 3)) % 2 == 0,
    _ => (((r + c) % 2) + ((r * c) % 3)) % 2 == 0,
  };

  /// Encodes UTF-8 [text] (up to 26 bytes) as a 25x25 Version 2-M QR matrix.
  static List<List<bool>> encodeVersion2M(String text) {
    final bytes = utf8.encode(text);
    if (bytes.length > 26) {
      throw ArgumentError(
        'QR Version 2-M payload too long (${bytes.length} > 26 bytes)',
      );
    }

    final bits = <int>[];
    void pushBits(int val, int len) {
      for (var i = len - 1; i >= 0; i--) {
        bits.add((val >> i) & 1);
      }
    }

    pushBits(0x04, 4); // Byte mode
    pushBits(bytes.length, 8);
    for (final b in bytes) {
      pushBits(b, 8);
    }
    for (var i = 0; i < 4 && bits.length < 28 * 8; i++) {
      bits.add(0);
    }
    while (bits.length % 8 != 0) {
      bits.add(0);
    }

    final dataCw = <int>[];
    for (var i = 0; i < bits.length; i += 8) {
      var v = 0;
      for (var j = 0; j < 8; j++) {
        v = (v << 1) | bits[i + j];
      }
      dataCw.add(v);
    }
    const padBytes = [0xec, 0x11];
    var pIdx = 0;
    while (dataCw.length < 28) {
      dataCw.add(padBytes[pIdx % 2]);
      pIdx++;
    }

    final allCw = [...dataCw, ..._rsEncode(dataCw, 16)];
    final streamBits = <int>[];
    for (final cw in allCw) {
      for (var b = 7; b >= 0; b--) {
        streamBits.add((cw >> b) & 1);
      }
    }
    for (var i = 0; i < 7; i++) {
      streamBits.add(0); // Version 2 remainder bits
    }

    const size = 25;
    final isFunc = List.generate(size, (_) => List<bool>.filled(size, false));
    final base = List.generate(size, (_) => List<bool>.filled(size, false));

    void setFunc(int r, int c, bool dark) {
      if (r >= 0 && r < size && c >= 0 && c < size) {
        isFunc[r][c] = true;
        base[r][c] = dark;
      }
    }

    void drawFinder(int tr, int tc) {
      for (var dr = -1; dr <= 7; dr++) {
        for (var dc = -1; dc <= 7; dc++) {
          final inOuter = dr >= 0 && dr <= 6 && dc >= 0 && dc <= 6;
          final onRing = inOuter && (dr == 0 || dr == 6 || dc == 0 || dc == 6);
          final inCore = dr >= 2 && dr <= 4 && dc >= 2 && dc <= 4;
          setFunc(tr + dr, tc + dc, onRing || inCore);
        }
      }
    }

    drawFinder(0, 0);
    drawFinder(0, size - 7);
    drawFinder(size - 7, 0);

    // Version 2 alignment pattern centered at (18, 18)
    for (var dr = -2; dr <= 2; dr++) {
      for (var dc = -2; dc <= 2; dc++) {
        final dist = dr.abs() > dc.abs() ? dr.abs() : dc.abs();
        setFunc(18 + dr, 18 + dc, dist != 1);
      }
    }

    // Timing patterns
    for (var i = 8; i <= size - 9; i++) {
      setFunc(6, i, i.isEven);
      setFunc(i, 6, i.isEven);
    }

    // Reserve format info + fixed dark module (17, 8)
    for (var i = 0; i <= 8; i++) {
      if (i != 6) {
        setFunc(8, i, false);
        setFunc(i, 8, false);
      }
    }
    for (var i = 0; i < 8; i++) {
      setFunc(8, size - 8 + i, false);
      setFunc(size - 8 + i, 8, false);
    }
    setFunc(17, 8, true);

    var bitIdx = 0;
    var upward = true;
    for (var col = size - 1; col >= 1; col -= 2) {
      if (col == 6) col--;
      for (var step = 0; step < size; step++) {
        final r = upward ? size - 1 - step : step;
        for (final c in [col, col - 1]) {
          if (!isFunc[r][c]) {
            base[r][c] = streamBits[bitIdx++] == 1;
          }
        }
      }
      upward = !upward;
    }

    List<List<bool>> applyMask(int mask) {
      final grid = List.generate(
        size,
        (r) => List.generate(
          size,
          (c) => isFunc[r][c] ? base[r][c] : base[r][c] != _maskBit(mask, r, c),
        ),
      );
      final fmt = _computeFormatBitsM(mask);
      bool bitAt(int pos) => ((fmt >> pos) & 1) == 1;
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
      for (var i = 0; i < 15; i++) {
        final (r, c) = tlCoords[i];
        grid[r][c] = bitAt(14 - i);
      }
      for (var i = 0; i < 7; i++) {
        grid[size - 1 - i][8] = bitAt(14 - i);
      }
      for (var i = 0; i < 8; i++) {
        grid[8][size - 8 + i] = bitAt(7 - i);
      }
      return grid;
    }

    int scorePenalty(List<List<bool>> grid) {
      var penalty = 0;
      for (var r = 0; r < size; r++) {
        var run = 1;
        for (var c = 1; c < size; c++) {
          if (grid[r][c] == grid[r][c - 1]) {
            run++;
          } else {
            if (run >= 5) penalty += 3 + (run - 5);
            run = 1;
          }
        }
        if (run >= 5) penalty += 3 + (run - 5);
      }
      for (var c = 0; c < size; c++) {
        var run = 1;
        for (var r = 1; r < size; r++) {
          if (grid[r][c] == grid[r - 1][c]) {
            run++;
          } else {
            if (run >= 5) penalty += 3 + (run - 5);
            run = 1;
          }
        }
        if (run >= 5) penalty += 3 + (run - 5);
      }
      for (var r = 0; r < size - 1; r++) {
        for (var c = 0; c < size - 1; c++) {
          final v = grid[r][c];
          if (v == grid[r][c + 1] &&
              v == grid[r + 1][c] &&
              v == grid[r + 1][c + 1]) {
            penalty += 3;
          }
        }
      }
      var darkCount = 0;
      for (var r = 0; r < size; r++) {
        for (var c = 0; c < size; c++) {
          if (grid[r][c]) darkCount++;
        }
      }
      final pct = ((darkCount * 100.0) / (size * size) - 50.0).abs();
      penalty += (pct ~/ 5) * 10;
      return penalty;
    }

    var bestGrid = applyMask(0);
    var bestScore = scorePenalty(bestGrid);
    for (var m = 1; m < 8; m++) {
      final candidate = applyMask(m);
      final sc = scorePenalty(candidate);
      if (sc < bestScore) {
        bestScore = sc;
        bestGrid = candidate;
      }
    }
    return bestGrid;
  }

  /// Renders a crisp QR Version 2-M inline SVG with an intentional `#FFFFFF`
  /// quiet zone and `#0F172A` modules so scanners stay reliable in Dark Mode.
  static String renderSvg(String text, String ariaLabel) {
    final grid = encodeVersion2M(text);
    const quiet = 4;
    final total = grid.length + quiet * 2;
    final segments = StringBuffer();
    for (var r = 0; r < grid.length; r++) {
      var c = 0;
      while (c < grid.length) {
        if (!grid[r][c]) {
          c++;
          continue;
        }
        final start = c;
        while (c < grid.length && grid[r][c]) {
          c++;
        }
        final run = c - start;
        segments.write('M${start + quiet},${r + quiet}h${run}v1h-${run}z');
      }
    }
    final safeLabel = ariaLabel
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;');
    return '<svg class="cd-qr-svg" viewBox="0 0 $total $total" width="160" height="160" role="img" aria-label="$safeLabel" shape-rendering="crispEdges">'
        '<rect width="$total" height="$total" fill="#FFFFFF"/>'
        '<path fill="#0F172A" d="$segments"/>'
        '</svg>';
  }
}
