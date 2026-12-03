import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

/// Generates a compact, valid 32x32 PNG-in-ICO matching `CivicIcons.faviconSvg`
/// (`#0B3D91` architectural badge + white checkmark) so legacy `/favicon.ico`
/// requests return 200 OK instead of 404.
Uint8List buildFaviconIco() {
  const size = 32;
  const rx = 4.0;
  const pad = 2.0;
  final raw = Uint8List(size * (1 + size * 4));

  for (var y = 0; y < size; y++) {
    final rowStart = y * (1 + size * 4);
    raw[rowStart] = 0; // PNG filter type 0
    for (var x = 0; x < size; x++) {
      final cx = x + 0.5;
      final cy = y + 0.5;
      final dx = math.max(pad + rx - cx, math.max(0.0, cx - (size - pad - rx)));
      final dy = math.max(pad + rx - cy, math.max(0.0, cy - (size - pad - rx)));
      final insideBadge = math.sqrt(dx * dx + dy * dy) <= rx;

      final d1 = _pointToSegmentDist(cx, cy, 10.2, 16.6, 14.3, 20.6);
      final d2 = _pointToSegmentDist(cx, cy, 14.3, 20.6, 22.2, 11.8);
      final onCheck = math.min(d1, d2) <= 1.85;

      final idx = rowStart + 1 + x * 4;
      if (onCheck && insideBadge) {
        raw[idx] = 255;
        raw[idx + 1] = 255;
        raw[idx + 2] = 255;
        raw[idx + 3] = 255;
      } else if (insideBadge) {
        raw[idx] = 0x0b;
        raw[idx + 1] = 0x3d;
        raw[idx + 2] = 0x91;
        raw[idx + 3] = 255;
      }
    }
  }

  final ihdr = ByteData(13)
    ..setUint32(0, size)
    ..setUint32(4, size)
    ..setUint8(8, 8) // bit depth
    ..setUint8(9, 6) // RGBA
    ..setUint8(10, 0)
    ..setUint8(11, 0)
    ..setUint8(12, 0);

  final compressed = Uint8List.fromList(ZLibCodec(level: 9).encode(raw));
  final png = _concat([
    Uint8List.fromList([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]),
    _pngChunk('IHDR', ihdr.buffer.asUint8List()),
    _pngChunk('IDAT', compressed),
    _pngChunk('IEND', Uint8List(0)),
  ]);

  final icoHeader = ByteData(22)
    ..setUint16(0, 0, Endian.little) // reserved
    ..setUint16(2, 1, Endian.little) // ICO type
    ..setUint16(4, 1, Endian.little) // 1 image
    ..setUint8(6, size)
    ..setUint8(7, size)
    ..setUint8(8, 0)
    ..setUint8(9, 0)
    ..setUint16(10, 1, Endian.little) // color planes
    ..setUint16(12, 32, Endian.little) // bits per pixel
    ..setUint32(14, png.length, Endian.little)
    ..setUint32(18, 22, Endian.little);

  return _concat([icoHeader.buffer.asUint8List(), png]);
}

double _pointToSegmentDist(
  double px,
  double py,
  double x1,
  double y1,
  double x2,
  double y2,
) {
  final dx = x2 - x1;
  final dy = y2 - y1;
  final lenSq = dx * dx + dy * dy;
  final t = lenSq == 0.0
      ? 0.0
      : (((px - x1) * dx + (py - y1) * dy) / lenSq).clamp(0.0, 1.0);
  final ex = px - (x1 + t * dx);
  final ey = py - (y1 + t * dy);
  return math.sqrt(ex * ex + ey * ey);
}

int _crc32(Uint8List buf) {
  var c = 0xffffffff;
  for (final byte in buf) {
    c ^= byte;
    for (var k = 0; k < 8; k++) {
      c = (c >>> 1) ^ ((c & 1) != 0 ? 0xedb88320 : 0);
    }
  }
  return (c ^ 0xffffffff) >>> 0;
}

Uint8List _pngChunk(String type, Uint8List data) {
  final len = ByteData(4)..setUint32(0, data.length);
  final typeBytes = Uint8List.fromList(type.codeUnits);
  final crcInput = _concat([typeBytes, data]);
  final crc = ByteData(4)..setUint32(0, _crc32(crcInput));
  return _concat([
    len.buffer.asUint8List(),
    typeBytes,
    data,
    crc.buffer.asUint8List(),
  ]);
}

Uint8List _concat(List<Uint8List> chunks) {
  var total = 0;
  for (final c in chunks) {
    total += c.length;
  }
  final out = Uint8List(total);
  var offset = 0;
  for (final c in chunks) {
    out.setAll(offset, c);
    offset += c.length;
  }
  return out;
}
